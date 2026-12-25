#!/usr/bin/env bash
# C08 — home A: the wekan-mcp board-scoped create defaults map, plus the
# spec-derived emit mode that keeps it a build artifact of CHECKLIST_SPEC
# rather than a second hand-maintained defaults list (plan Q10, DECISIONS D36).
#
# Two properties carry the risk. First, the deployment value must be DERIVED
# from the spec (w5 pins equality against the imported spec, so C07's values
# cannot drift from what a deployment would carry). Second, the change is inert
# in production until the owner runs the container fan and the three
# Renovate-managed image pins: w7 proves no manifest moved, and w8 requires the
# skill to say so instead of implying a live effect.
#
# Red posture (D89 leg C re-pin): C08's source half landed on the recon base at
# leg B, so w1-w8 are green; w6's ticket-era three-non-empty-bags premise was
# DELETED (main ships all-empty checked bags by the owner's 2026-12-06 ruling,
# D18) and replaced by the posture arm plus a synthetic-spec derivation control.
# w9 skips where the container's dependencies are not installed.
#
# Run: bash tests/cf194/c08-create-defaults.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

BOARD_ID="TNQJ2BrXenZovngTS"
LIB="$TMP/lib.py"

# --- w1: one env var, read defensively, next to the read-only tier --------
python3 - "$SERVER_PY" <<'PY' || fail "w1: server.py has no defensive WEKAN_CREATE_DEFAULTS_JSON read (a bad blob must never become a startup death the way a bad credential legitimately is)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
i = text.find("WEKAN_CREATE_DEFAULTS_JSON")
assert i != -1, "the board defaults map env var is not read at all"
head = text[max(0, i - 900):i + 1200]
assert "WEKAN_MCP_READ_ONLY" in text[:i], "the new read does not sit in the import region beside the READ_ONLY tier"
assert re.search(r"except", head), "the parse has no except — a malformed blob would raise at import and kill the pod"
assert re.search(r"warn", head, re.I), "a malformed blob is not reported as one warning line"
assert re.search(r"=\s*\{\}|\.get\(\)\s*$|\{ *\}", head), "the degrade does not land on an empty map"
PY
ok "w1: the map is read once at import beside READ_ONLY, and a malformed value degrades to empty with a warning"

# --- w2: create_card resolution — caller wins, board map fills the None case
python3 - "$SERVER_PY" <<'PY' || fail "w2: create_card does not resolve the map the way the contract says (None consults the board, an explicit argument always wins)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
# SYNC def is the contract: create_card is a plain def at the ticket base
# (measured: git show 5b968ceb7:...server.py line 669 reads 'def create_card(',
# zero 'async def create_card' hits in that blob), and C08 asked for no
# signature change. It must STAY sync: tools.sh t2's registry arithmetic walks
# ast.FunctionDef decorators, so an async def would drop create_card from the
# write-tool count (21 -> 20) and redden t2 — a test-fixable-looking red whose
# real cost is registry drift. A future genuine async migration re-pins t2's
# walk FIRST, then relaxes this. The optional group keeps both spellings
# readable today.
m = re.search(r"(?:async\s+)?def create_card\(.*?(?=\nasync def |\ndef |\Z)", text, re.S)
assert m, "no create_card definition found"
body = m.group(0)
assert re.search(r"default_checked is None", body), "the board map is not gated on the caller having passed nothing (an empty dict must stay a full override)"
assert re.search(r"_BOARD_CREATE_DEFAULTS|BOARD_CREATE_DEFAULTS|CREATE_DEFAULTS", body), "create_card never consults the board map"
assert "_apply_default_checked(" in body, "the resolved map is not fed to the existing applier (a second applier would fork the poll and the outcome buckets)"
assert re.search(r"(caller|board_map|none)", body), "the per-create source log line is missing (the design note's observability leg)"
PY
ok "w2: create_card consults the map only when default_checked is None and reuses the existing applier"

# --- w3: the caller-visible surface is unchanged --------------------------
python3 - "$SERVER_PY" <<'PY' || fail "w3: create_card's argument tail or its outcome contract moved (callers must see no change)"
import ast, re, sys
src = open(sys.argv[1], encoding="utf-8").read()
tree = ast.parse(src)
found = None
for node in ast.walk(tree):
    if isinstance(node, (ast.AsyncFunctionDef, ast.FunctionDef)) and node.name == "create_card":
        found = node
assert found, "no create_card function"
args = [a.arg for a in found.args.args]
assert args[-3:] == ["default_checked", "parent_id", "position"], f"create_card tail is {args[-3:]} (wekan-mcp tools.sh t9 pins this order)"
assert found.args.args[-3].annotation is not None, "default_checked must keep its Optional[dict] annotation"
body = ast.get_source_segment(src, found)
assert '"default_checked"' in body, "the response key default_checked is gone"
for bucket in ("checked", "missing", "failed"):
    assert bucket in src.split("def create_card")[0] + body, f"the outcome bucket {bucket!r} is no longer part of the contract"
PY
ok "w3: the create_card tail args and the {checked, missing, failed} outcome shape are untouched"

# --- w4: no new tool, no new verb ----------------------------------------
python3 - "$SERVER_PY" "$BASE" <<'PY' || fail "w4: the registered tool surface changed (this chunk adds behaviour to create_card, never a tool)"
import ast, json, subprocess, sys
path, base = sys.argv[1:3]

def names(src):
    out = []
    for node in ast.walk(ast.parse(src)):
        if isinstance(node, (ast.AsyncFunctionDef, ast.FunctionDef)):
            for d in node.decorator_list:
                flat = ast.unparse(d)
                if flat.startswith("mcp.tool") or flat.startswith("@mcp.tool"):
                    out.append(node.name)
    return sorted(out)

now = names(open(path, encoding="utf-8").read())
before = names(subprocess.run(["git", "show", f"{base}:{path}"], check=True, stdout=subprocess.PIPE).stdout.decode())
assert now == before, f"registered tools changed: added {sorted(set(now) - set(before))}, removed {sorted(set(before) - set(now))}"
PY
ok "w4: the registered tool set is byte-equal to the ticket base (no new tool, no schema change)"

# --- w5 + w6: the emit mode is derived from the spec, never a twin --------
OUT=$(python3 scripts/provision-board.py --emit-create-defaults-env "$BOARD_ID" 2>"$TMP/emit.err") || fail "w5: scripts/provision-board.py --emit-create-defaults-env $BOARD_ID failed: $(tail -n 3 "$TMP/emit.err")"
printf '%s' "$OUT" | jq -e 'type == "object"' >/dev/null || fail "w5: the emit mode did not print a JSON object"
printf '%s' "$OUT" | jq -e --arg b "$BOARD_ID" 'has($b)' >/dev/null || fail "w5: the emitted map is not keyed by the board id it was given"
python3 - "$OUT" "$LIB" "$BOARD_ID" "$TMP/emit.json" <<'PY' || fail "w6: the emitted value is not exactly CHECKLIST_SPEC's checked bags (a hand-maintained twin is the failure this mode exists to prevent)"
import json, subprocess, sys
emitted_raw, lib, board, dump = sys.argv[1:5]
emitted = json.loads(emitted_raw)
spec = json.loads(subprocess.run([sys.executable, lib, "spec"], check=True, stdout=subprocess.PIPE).stdout)["CHECKLIST_SPEC"]
want = {t: e["checked"] for t, e in spec.items() if e["checked"]}
open(dump, "w").write(emitted_raw)
got = emitted[board]
assert got == want, f"emitted {got}, the spec declares {want}"
PY
ok "w6a/w6: the emitted map parses, is keyed by the board id, and equals the spec's checked bags exactly (no second artifact)"

# --- w6 posture: the shipped spec's bags are ALL EMPTY, by ruling ----------
# D89/D18 (owner ruling of 2026-12-06, recorded in the engine's own comment):
# nothing arrives checked — the blank defaults govern and the rule carries no
# checkItem extra. The ticket-era arm demanded three NON-EMPTY bags here; that
# premise belonged to the retired Q5 generation, so it is deleted, not
# loosened: what this arm now pins is the emptiness itself, as a dated,
# visible law. A future non-empty bag is a deliberate change that must amend
# this arm and tests/wekan-board-provision/checklist-cutover.sh t8 in the same
# commit — t8 is the cross-check (same posture, engine side), never a second
# contradictor.
python3 - "$LIB" <<'PY' || fail "w6 posture: the shipped CHECKLIST_SPEC departed from the all-empty checked-bag posture without amending this arm and checklist-cutover t8 (D18/D89)"
import json, subprocess, sys
spec = json.loads(subprocess.run([sys.executable, sys.argv[1], "spec"], check=True, stdout=subprocess.PIPE).stdout)["CHECKLIST_SPEC"]
assert len(spec) == 5, f"{len(spec)} checklists, want the five (Services/Type/Model(s)/Lifecycle/Human in the Loop)"
bad = {t: e["checked"] for t, e in spec.items() if e["checked"]}
assert not bad, f"checked bags are no longer all empty: {bad} — a checked default is now a dated owner decision (D18), amend this arm and t8 explicitly"
PY
ok "w6 posture: five checklists, every checked bag empty — the arriving-blank law pinned deliberately (D18/D89; t8 agrees engine-side)"

# --- w6c: derivation is LIVE — a synthetic non-empty spec must move the emit --
# The emptiness above makes the equality arm alone vacuous ({} == {}). This
# control drives the SAME emit mode against a /tmp copy of the engine whose
# CHECKLIST_SPEC carries real items in three bags: the emitted map must follow
# the synthetic spec exactly. A transcribed twin would keep emitting the real
# (empty) bags and redden here; a derived map follows. Then the emitted blob
# is round-tripped through the server's own import-time resolve block
# (extracted verbatim, F34-guarded) under WEKAN_CREATE_DEFAULTS_JSON, and every
# emitted item must be a member of its checklist's items — the resolve path
# can only ever tick real items, so the round-trip proves the ticks land.
py spec >"$TMP/spec.json"
python3 - "$TMP/spec.json" "$TMP/emit.json" "$BOARD_ID" "$LIB" <<'PY' || fail "w6c: derivation or the server-resolve round-trip failed (detail above)"
import ast, json, os, re, subprocess, sys
spec_path, emit_path, board, lib = sys.argv[1:5]
spec = json.load(open(spec_path))["CHECKLIST_SPEC"]
real_emitted = json.load(open(emit_path))[board]
# synthetic bags: first two items of each of the three kickoff-answer checklists
pick = ["Model(s)", "Lifecycle", "Human in the Loop"]
syn_bags = {t: spec[t]["items"][:2] for t in pick}
src = open("scripts/provision-board.py", encoding="utf-8").read()
syn_src = src
for t in pick:
    names = {t: None}
    # rewrite only this checklist's checked list inside its CHECKLIST_SPEC entry
    pat = re.compile(r'("' + re.escape(t) + r'": \{[^}]*?"checked": )\[\]')
    syn_src, n = pat.subn(lambda m: m.group(1) + json.dumps(syn_bags[t]), syn_src, count=1)
    assert n == 1, f"could not patch the checked bag of {t} in the synthetic engine copy"
assert syn_src != src
ast.parse(syn_src)
with open("/tmp/opencode/c08w6-syn-provision.py", "w") as f:
    f.write(syn_src)
out = subprocess.run([sys.executable, "/tmp/opencode/c08w6-syn-provision.py", "--emit-create-defaults-env", board],
                     capture_output=True, text=True, check=True).stdout
syn_emitted = json.loads(out)[board]
assert syn_emitted == syn_bags, f"the synthetic spec declares {syn_bags}, the emit mode printed {syn_emitted} — the map is transcribed, not derived"
assert real_emitted == {}, f"the REAL spec emitted {real_emitted}, want {{}} (the posture arm's twin fact)"
# round-trip through the server's own resolve block, extracted verbatim (F34:
# non-empty + ast.parse before exec); the surrounding imports/names are seeded.
srv = open("containers/wekan-mcp/wekan_mcp/server.py", encoding="utf-8").read()
m = re.search(r"(?ms)^BOARD_CREATE_DEFAULTS: dict = \{\}\n(?:.*?\n)*?(?=^# The credential)", srv)
assert m, "the server defaults block could not be located (moved — re-read the region, do not fake it)"
block = m.group(0)
assert len(block) > 200, f"extracted resolve block too small ({len(block)} B)"
ast.parse(block)
import logging, json as _json
ns = {"os": os, "json": _json, "log": logging.getLogger("w6c")}
blob = _json.dumps(syn_emitted)
os.environ["WEKAN_CREATE_DEFAULTS_JSON"] = blob
exec(compile(block, "<server-resolve>", "exec"), ns)
got = ns["BOARD_CREATE_DEFAULTS"]
assert got == syn_bags, f"the server resolve path read {got}, the emitted blob said {syn_bags} — the round-trip lost the ticks"
for t, items in got.items():
    for it in items:
        assert it in spec[t]["items"], f"emitted tick {t}/{it} is not a real item — the server would drop it at resolve"
del os.environ["WEKAN_CREATE_DEFAULTS_JSON"]
print("ok: w6c derivation-live + resolve round-trip")
PY
ok "w6c: a synthetic non-empty spec moves the emit map exactly (derivation live), the real spec emits the empty map, and the blob round-trips through the server's resolve block ticking only real items"
if python3 scripts/provision-board.py --emit-create-defaults-env >/dev/null 2>&1; then
  fail "w6: the emit mode invented a board id when none was given (it must refuse — a fabricated id ships a map no board reads)"
fi
ok "w6b: the emit mode refuses to invent a board id"

# --- w7: inert in production is a fact, and the diff proves it -----------
# Sanctioned-edit ledger (the ad-298 t9 class): AD-309 C02 (owner Q2) issues
# the corrected-roster rules artifact and its README lineage row at the
# lane-inert charts/wekan/rules/ home (the cf-196 placement ruling) — those
# exact two paths are admitted; every OTHER services/** or charts/** path
# still fails (the pins are Renovate's and the merge is the owner's).
SANCTIONED_AD309_C02='^charts/wekan/rules/(board-rules-v12\.99-hitl-corrected\.json|README\.md)$'
# AD-382 C07 (2026-12-19, dated): the LiteLLM tier-indirection chunk — the
# owner-ruled Q7 rider (Chart.yaml appVersion sync) + the plan-approved
# values-layer anchor refactor + its authoring-layer test arm. Exact paths;
# every OTHER services/** or charts/** path still fails.
SANCTIONED_AD382_C07='^charts/litellm/(Chart\.yaml|values\.yaml|tests/test_tier_authoring\.py)$'
BAD=$(changed_paths | grep -E '^(services|charts)/' | grep -vE "$SANCTIONED_AD309_C02|$SANCTIONED_AD382_C07" || true)
[ -z "$BAD" ] || fail "w7: this branch touches a manifest an agent must not move ($BAD) — the pins are Renovate's and the merge is the owner's"
grep -q 'wekan-mcp:v162' services/dev/prod/values.yaml 2>/dev/null \
  || fail "w7: the deployed pin is no longer :v162 in services/dev/prod/values.yaml — if the owner's fan landed, this chunk's inert-in-production wording needs re-checking"
ok "w7: no services/** or charts/** path moved; the deployed pods still sit on the pinned image (source-only, inert until the owner's legs)"

# --- w8: the skill documents the map and its own evidence stamp ----------
python3 - skills/wekan/wekan-mcp/SKILL.md <<'PY' || fail "w8: the skill does not document the map, the override rule and the source-only evidence stamp"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "WEKAN_CREATE_DEFAULTS_JSON" in text, "the env var is undocumented"
assert re.search(r"overrides|override", text, re.I), "the explicit-argument-override rule is not documented"
assert re.search(r"CHECKLIST_SPEC", text), "the skill never cites the spec as the map's content home"
assert re.search(r"source[- ]only|not (yet )deployed|until the owner", text, re.I), "the row is stamped as if it were live (the deployed-build-lag law runs the other way: say what is source-only)"
assert re.search(r"checked.{0,40}missing.{0,40}failed", text, re.S), "the caller's duty to read the outcome buckets is not documented"
PY
ok "w8: skills/wekan/wekan-mcp/SKILL.md documents the map, the override, the buckets and its own source-only status"

# --- w9: the malformed-env import leg (needs the container's deps) ------
if python3 -c "import fastmcp" >/dev/null 2>&1; then
  if WEKAN_CREATE_DEFAULTS_JSON='{not json' python3 -c "import sys; sys.path.insert(0, 'containers/wekan-mcp'); import wekan_mcp.server" >"$TMP/import.log" 2>&1; then
    ok "w9: the module imports with a junk defaults blob (no import-time raise)"
  else
    tail -n 5 "$TMP/import.log" >&2
    fail "w9: importing the module with a junk defaults blob raises (AC 4: the server must stay up with an empty map)"
  fi
else
  skip "w9: fastmcp is not installed in this checkout — the junk-env import leg belongs to the container image, not-run here"
fi

run_suite tests/wekan-mcp/tools.sh
run_suite tests/wekan-mcp/skill-surface.sh
run_suite tests/wekan-mcp/card-details.sh
run_suite tests/wekan-mcp/create-card-position.sh
run_suite tests/wekan-board-provision/surface.sh
run_suite tests/cf96-lifecycle/surface.sh
run_suite tests/provider-loops/surface.sh
if python3 -m compileall -q containers/wekan-mcp/wekan_mcp scripts/provision-board.py >"$TMP/compile.log" 2>&1; then
  ok "w10: python3 -m compileall -q on the container package and the engine passes"
else
  tail -n 8 "$TMP/compile.log" >&2
  fail "w10: compileall fails on containers/wekan-mcp/wekan_mcp or scripts/provision-board.py"
fi

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
