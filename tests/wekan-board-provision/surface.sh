#!/usr/bin/env bash
# Board-provisioning engine + skill + command contract
# (2026/2026-10-cf-90-feat-board-coord-improvements, C01).
#
# Pins chunks/C01.md "## Tests" + AC1-AC8: the offline stdlib-only engine
# (snapshot in, ordered action list out — idempotent by diffing the built-in
# spec against the snapshot), the hand-written skills/wekan-board-provision
# procedure text, the generated /wekan-board-provision command, and the Inbox
# contract (ensured in Backlog, never mirrored into Planning, never Bucket-
# labeled or ruled). AC trace: t1[determinism] t2[AC1 exact action set +
# ids-resolve-at-apply] t3[AC2 idempotence] t4[AC4 offline/credential-free]
# t5[AC5 skill text pins] t6[command trio generated+parses, AGENTS discover-
# ability] t7[swimlaneName:Planning cross-fire guard — RESEARCH F1]
# t8[AC3 Inbox contract both variants] t9[cf-106 C02 AC1/AC3, re-pinned cf-178
# C02/D18 — the hand-managed provision skill states the four Model(s) options
# arriving UNCHECKED with no default-check instruction, the retired label stays
# out of this current-state surface, and the four-item closure holds — with
# posture-stripped, re-added-default-check, retired-label and fifth-item
# controls].
#
# cf-140 C09 (lineage recorded): the spec grows the Awaiting Answers + Timeout
# ensures (O3 = PROVISION BOTH, ruled 2026-11-23) into the In Process swimlane
# — the INBOX_LIST pattern (case-insensitive title match, never-rename, no
# Bucket label, no rule pair, never mirrored). New p1-p5 pin the C09 chunk
# AC1-AC5; t2/t3 re-pin for the grown spec (the test owner's re-pin per the
# t2 header note — the live plan gains exactly the two new create_list
# actions, 29 -> 31; the pre-C09 full fixture now emits exactly those two).
# The schema-2 fixture variants are NOT added: the list-ensure legs run
# schema-independent of the checklist_extras leg (the schema-2 fixtures above
# pin that leg; a schema-2 copy of the C09 pair would add no coverage).
# Red posture: p1-p5 designed red until C09 dev lands the engine constants +
# ensures, the skill spec bullets, and the boards-skill enumeration; t2/t3
# re-pin red until the same dev lands. t8 stays valid: both its fixtures lack
# the two new lists, so their plans carry the same two ensures and the Inbox
# delta is unchanged.
#
# ENGINE JSON CONTRACT (dev implements to this — fixed here because the
# assertions below are the interface): stdout is a JSON array of objects,
#   {"action":"create_list","title":<str>,"swimlane":<swimlane-name>}
#   {"action":"create_label","name":<str>,"color":<str>}
#   {"action":"create_rule","title":"Bucket: <list> — <activityType>",
#    "trigger":{"activityType":<createCard|moveCard>,"listName":<str>,
#               "swimlaneName":"Planning"},"label":"Bucket: <list>"}
# in that shape, in any order (t2 compares order-normalized; t1 pins that a
# given snapshot always renders byte-identical). --format text renders one
# human-readable line per action; content shape is dev's, determinism is not.
#
# Fixtures are data (t2 asserts titles/names only — the engine keys on titles;
# the live snapshot embeds the planning-prefetch In-Process ids and synthetic
# others). Dev MUST re-probe and regenerate ai-dev-live-2026-10-31.json for
# realism (C01 Files-in-scope note); if the regenerated live state drifts from
# AC1's recorded action set (2 create_list / 8 bucket labels / 16 rules /
# 2 provider labels + 1 Research: Parallel ensure since the cf-96 C08 spec grew), the EXPECTED SET below re-pins via the test owner —
# never by relaxing a count here.
#
# Red posture: everything here is designed-red until C01 dev lands
# scripts/provision-board.py + the skill + the command; every red names the
# missing surface, never a harness fault. Self-contained: the cf-90 C01 gate
# is `bash tests/wekan-board-provision/surface.sh` (all ids); no check in this
# file invokes any suite carrying the known pre-existing reds (gate t17 /
# coord-inwork i4 / session-origin s4 / kickoff-branch m4 / wekan-mcp
# create-list t2) — those predate cf-90 (warm-location permissions drift and
# the merged cf-68 base, tracked outside this ticket) and stay out of cf-90
# gates per this ticket's DECISIONS/FRICTION baseline note.
#
# No live board is touched (C01 AC8): engine reads fixtures only; no network,
# no credentials, anywhere in this suite either.
#
# Usage:
#   bash tests/wekan-board-provision/surface.sh           # t1..t9, p1..p5
#   bash tests/wekan-board-provision/surface.sh t2 t8 p1  # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ENGINE="scripts/provision-board.py"
SKILL="skills/wekan-board-provision/SKILL.md"
CMD_SRC=".rulesync/commands/wekan-board-provision.md"
CMD_GEN=".opencode/commands/wekan-board-provision.md"
RULES_SRC=".rulesync/rules/overview.md"
FXDIR="tests/wekan-board-provision/fixtures"
LIVE_FX="$FXDIR/ai-dev-live-2026-10-31.json"
FULL_FX="$FXDIR/ai-dev-full-provisioned.json"
NOINBOX_FX="$FXDIR/ai-dev-no-inbox.json"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/board-provision-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

NOAWAIT_FX="$FXDIR/ai-dev-no-awaiting-answers.json"
PROV_FX="$FXDIR/ai-dev-awaiting-answers-provisioned.json"

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["t$i"]=1; done
  for i in 1 2 3 4 5; do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^(t[1-9]|p[1-5])$ ]] || fail "unknown check id '$a' (expected t1..t9 or p1..p5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Fixtures are this suite's own data: validate them before blaming dev.
for fx in "$LIVE_FX" "$FULL_FX" "$NOINBOX_FX" "$NOAWAIT_FX" "$PROV_FX"; do
  python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$fx" \
    || fail "harness: $fx is not valid JSON — the test data itself is broken (report, do not blame dev)"
done

cat >"$TMP/win.py" <<'PY'
# Co-location window (sibling-suite convention): needles must read as ONE
# passage of the skill text; --ci folds case so prose pins survive register.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower(); needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1:
        have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best:
            best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0:
            have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

engine_guard() {
  [ -f "$ENGINE" ] \
    || fail "$1[C01]: $ENGINE does not exist yet — the offline engine is C01's first task (designed red before C01 dev, not a harness fault)"
}

run_engine() { # run_engine <out-name> <fixture> <extra args...>
  local name="$1" fx="$2"; shift 2
  python3 "$ENGINE" --fixture "$fx" "$@" >"$TMP/$name.json" 2>"$TMP/$name.err"
}

# --- t1: determinism — same fixture, byte-identical output --------------------
if want t1; then
  engine_guard "t1"
  run_engine a "$LIVE_FX" --format json || { cat "$TMP/a.err" >&2; fail "t1[C01 AC-1'']: engine exited nonzero on the live fixture"; }
  run_engine b "$LIVE_FX" --format json || fail "t1: engine exited nonzero on the second live-fixture run"
  cmp -s "$TMP/a.json" "$TMP/b.json" \
    || fail "t1[C01 determinism]: two --format json runs on the SAME fixture differ — the action list must be deterministic (the zero-action verify loop depends on stable diffs)"
  run_engine ta "$LIVE_FX" --format text || fail "t1: engine exited nonzero in text format"
  run_engine tb "$LIVE_FX" --format text || fail "t1: second text run nonzero"
  cmp -s "$TMP/ta.json" "$TMP/tb.json" \
    || fail "t1[C01 determinism]: two --format text runs on the SAME fixture are not byte-identical"
  ok "t1: engine is deterministic — byte-identical repeats in both json and text formats"
fi

# --- t2: the live fixture emits EXACTLY the AC1 action set --------------------
if want t2; then
  engine_guard "t2"
  # --dry-run is a documented no-op shape: the deterministic engine IS the dry
  # run (plan Commands + skill step 2), so both invocations must agree.
  run_engine plain "$LIVE_FX" --format json || { cat "$TMP/plain.err" >&2; fail "t2: engine nonzero"; }
  run_engine dry  "$LIVE_FX" --dry-run --format json || { cat "$TMP/dry.err" >&2; fail "t2[plan Commands]: \`python3 scripts/provision-board.py --fixture <live> --dry-run\` shape nonzero — the exact invocation the plan's Commands line runs"; }
  cmp -s "$TMP/plain.json" "$TMP/dry.json" \
    || fail "t2[C01 skill step 2]: --dry-run output differs from the plain run — the engine always emits the plan; the flag must not change it"
  if ! python3 - "$TMP/dry.json" "$LIVE_FX" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
assert isinstance(got, list), f"engine JSON must be a top-level array of actions, got {type(got).__name__}"
fx = json.load(open(sys.argv[2]))
planning_after = ["Context", "CICD", "Home Assistant", "Dev Env", "Research", "Features", "Outside Process", "Wekan"]
exp = []
for t in ("Outside Process", "Wekan"):
    exp.append({"action": "create_list", "title": t, "swimlane": "Planning"})
for t in planning_after:
    exp.append({"action": "create_label", "name": f"Bucket: {t}", "color": "darkgreen"})
for t in planning_after:
    for at in ("createCard", "moveCard"):
        exp.append({"action": "create_rule", "title": f"Bucket: {t} — {at}",
                    "trigger": {"activityType": at, "listName": t, "swimlaneName": "Planning"},
                    "label": f"Bucket: {t}"})
exp.append({"action": "create_label", "name": "Provider: API", "color": None})
exp.append({"action": "create_label", "name": "Provider: Local", "color": None})
exp.append({"action": "create_label", "name": "Research: Parallel", "color": None})
# cf-140 C09 (spec growth, O3 = PROVISION BOTH): the two In Process ensures.
# Re-pinned by the test owner per the header note above — the live 2026-10-31
# fixture predates both lists, so the grown engine adds exactly these two.
exp.append({"action": "create_list", "title": "Awaiting Answers", "swimlane": "In Process"})
exp.append({"action": "create_list", "title": "Timeout", "swimlane": "In Process"})
key = lambda a: json.dumps(a, sort_keys=True)
norm = sorted(map(key, got))
# provider-label colors are NOT pinned (the spec fixes only the bucket color):
# mask them, and reject empty/non-string colors while doing so.
for want_mask in ("Provider: API", "Provider: Local", "Research: Parallel"):
    for i, s in enumerate(norm):
        a = json.loads(s)
        if a.get("action") == "create_label" and a.get("name") == want_mask:
            c = a.get("color")
            assert isinstance(c, str) and c, f"{want_mask}: create_label needs a non-empty string color, got {c!r}"
            a["color"] = None
            norm[i] = key(a)
norm.sort()  # masking rewrites the sort key; the pre-mask order is stale
expn = sorted(map(key, exp))
if norm != expn:
    extra = [json.loads(s) for s in norm if s not in expn]
    missing = [a for a in (json.loads(s) for s in expn) if key(a) not in norm]
    print(f"action-set drift on the live fixture. got {len(got)} actions, want {len(exp)}.")
    print(f"unexpected: {json.dumps(extra, ensure_ascii=False)}")
    print(f"missing:    {json.dumps(missing, ensure_ascii=False)}")
    sys.exit(1)
lists = [a for a in got if a["action"] == "create_list"]
labels = [a for a in got if a["action"] == "create_label"]
rules = [a for a in got if a["action"] == "create_rule"]
assert (len(lists), len(labels), len(rules)) == (4, 11, 16), \
    f"AC1 shape (cf-140 C09 re-pin): want 4 create_list (2 Planning + 2 In Process) + 8 bucket + 2 provider + 1 Research: Parallel create_label + 16 create_rule, got {len(lists)}+{len(labels)}+{len(rules)}"
for a in labels:
    assert a["name"].startswith(("Provider:", "Research: Parallel")) or a["color"] == "darkgreen", \
        f"bucket label {a['name']!r} carries color {a['color']!r}, want the Bucket Color swatch 'darkgreen'"
print("exact")
PY
  then fail "t2[C01 AC1 / cf-140 C09 re-pin]: live-fixture action set differs from the AC1 contract above (got 31 actions: 4 create_list [2 Planning + 2 In Process] + 8 Bucket + 2 Provider labels + 1 Research: Parallel ensure + 16 rules)"; fi
  ok "t2[C01 AC1 / cf-140 C09 re-pin]: live fixture -> EXACTLY 4 create_list (2 Planning + 2 In Process: Awaiting Answers + Timeout) + 8 Bucket(darkgreen) + 2 Provider labels + 1 Research: Parallel ensure + 16 rule records, nothing else"
fi

# --- t2b control (runs with t2): titles-only — ids are for realism alone -------
if want t2; then
  python3 - "$LIVE_FX" "$TMP/scrambled.json" <<'PY'
import json, sys
fx = json.load(open(sys.argv[1]))
n = 0
def fake(_):
    global n
    n += 1
    return f"scrambledId{n:04d}"
fx["board"]["id"] = fake(None)
mapping = {}
for name, sid in list(fx["swimlanes"].items()):
    new = fake(sid)
    mapping[sid] = new
    fx["swimlanes"][name] = new
fx["lists"] = {mapping[k]: v for k, v in fx["lists"].items()}
for r in fx["rules"]:
    for k in list(r):
        pass  # normalized rule records are title/trigger/action only — no ids
json.dump(fx, open(sys.argv[2], "w"), ensure_ascii=False, indent=2)
PY
  run_engine scr "$TMP/scrambled.json" --format json \
    || { cat "$TMP/scr.err" >&2; fail "t2[ids-at-apply]: engine nonzero on the id-scrambled fixture — the engine must read the snapshot without depending on ids"; }
  run_engine ref "$LIVE_FX" --format json || fail "t2[ids-at-apply]: reference run nonzero"
  cmp -s "$TMP/scr.json" "$TMP/ref.json" \
    || fail "t2[C01 Tests note]: swapping every swimlane/board id changed the emitted plan — the engine keys on TITLES and names; ids resolve at apply time (test's words, C01 '## Tests')"
  ok "t2[ids-at-apply]: plan is id-independent — scrambling snapshot ids changes nothing"
fi

# --- t3: the pre-C09 full fixture emits EXACTLY the two new ensures (re-pin) ---
# cf-140 C09 re-pin: ai-dev-full-provisioned.json is the 2026-10-31 end state —
# it predates the Awaiting Answers + Timeout lists, so the grown engine must add
# exactly those two and nothing else (additive-only: it never deletes; a fully
# provisioned board stays silent). The zero-action law for the grown spec lives
# in p2 against the new provisioned fixture.
if want t3; then
  engine_guard "t3"
  run_engine full "$FULL_FX" --format json || { cat "$TMP/full.err" >&2; fail "t3[cf-140 C09 re-pin]: engine nonzero on the pre-C09 full-provisioned fixture"; }
  if ! python3 - "$TMP/full.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
key = lambda a: json.dumps(a, sort_keys=True)
want = sorted([
    json.dumps({"action": "create_list", "title": "Awaiting Answers", "swimlane": "In Process"}, sort_keys=True),
    json.dumps({"action": "create_list", "title": "Timeout", "swimlane": "In Process"}, sort_keys=True),
])
norm = sorted(map(key, got))
if norm != want:
    print(f"pre-C09 full fixture must emit EXACTLY the two C09 ensures and nothing else; got {len(got)}: {json.dumps(got, ensure_ascii=False)}")
    sys.exit(1)
print("two-ensures-only")
PY
  then fail "t3[cf-140 C09 re-pin / additive-only]: the pre-C09 full fixture did not emit exactly the two In Process ensures (reason above)"; fi
  run_engine fulltxt "$FULL_FX" --dry-run || fail "t3: plan-Commands dry-run shape nonzero on the full fixture"
  ok "t3[cf-140 C09 re-pin]: pre-C09 full fixture -> EXACTLY the two In Process ensures (Awaiting Answers + Timeout), nothing else — additive-only posture"
fi

# --- t4: offline engine — no network imports, no credential surface (AC4) -----
if want t4; then
  engine_guard "t4"
  if ! python3 - "$ENGINE" <<'PY'
import ast, re, sys
path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)
mods = set()
for n in ast.walk(tree):
    if isinstance(n, ast.Import):
        mods.update(a.name.split(".")[0] for a in n.names)
    elif isinstance(n, ast.ImportFrom) and n.module:
        mods.add(n.module.split(".")[0])
banned = {"socket", "ssl", "urllib", "http", "httpx", "requests", "urllib3",
          "aiohttp", "ftplib", "smtplib", "telnetlib", "websocket"}
hit = sorted(mods & banned)
if hit:
    print(f"network-capable imports: {hit} — the engine diffs a snapshot offline; applying is the skill's job (C01 AC4)")
    sys.exit(1)
envs = []
for n in ast.walk(tree):
    if isinstance(n, ast.Attribute) and isinstance(n.value, ast.Name) \
       and n.value.id == "os" and n.attr in ("environ", "getenv", "env"):
        envs.append(f"os.{n.attr} at line {n.lineno}")
    if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute) \
       and isinstance(n.func.value, ast.Name) and n.func.value.id == "os" \
       and n.func.attr == "getenv":
        envs.append(f"os.getenv() at line {n.lineno}")
if envs:
    print(f"credential env reads present: {envs} — the engine is credential-free (AC4)")
    sys.exit(1)
cred = re.compile(r"^--?[a-z-]*(token|password|secret|credential|api.?key|auth)", re.I)
opts = [c for c in ast.walk(tree) if isinstance(c, ast.Constant)
        if isinstance(c.value, str) and cred.match(c.value)]
if opts:
    print(f"credential-shaped CLI arguments: {[o.value for o in opts]} — apply is never the engine's (AC4)")
    sys.exit(1)
print("offline")
PY
  then fail "t4[C01 AC4]: the engine is not credential-free/offline — reasons above"; fi
  ok "t4[C01 AC4]: stdlib offline engine — no network imports, no env credential reads, no credential arguments"
fi

# --- t5: skill text pins (AC5) --------------------------------------------------
if want t5; then
  [ -f "$SKILL" ] \
    || fail "t5[C01]: $SKILL does not exist yet — the operational procedure is C01's second task (designed red before C01 dev)"
  if ! python3 - "$SKILL" <<'PY'
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "skill has no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
assert fm.get("name") == "wekan-board-provision", f"name is {fm.get('name')!r}"
assert (fm.get("description") or "").strip(), "description empty"
PY
  then fail "t5[C01]: the skill frontmatter is not a parseable wekan-board-provision contract (reason above)"; fi
  grep -qiE 'dry.?run' "$SKILL" \
    || fail "t5[C01 AC5]: the skill never names the dry run — the printed action plan + human confirmation comes before any apply (dry-run-first)"
  python3 "$TMP/win.py" --ci "$SKILL" 900 'action plan' 'confirm' \
    || fail "t5[C01 AC5]: dry-run-first is not stated as: engine output IS the action plan, printed and human-confirmed before apply"
  python3 "$TMP/win.py" --ci "$SKILL" 600 'never delete' 'backlog' \
    || fail "t5[C01 AC5]: the additive-only invariant is missing — a Planning list absent from Backlog is NEVER deleted"
  python3 "$TMP/win.py" --ci "$SKILL" 700 'case-insensitiv' 'rename' \
    || fail "t5[C01 AC5]: case-insensitive title matching with never-rename is not stated (the Farm 'Outside Proccess' typo must survive untouched)"
  python3 "$TMP/win.py" --ci "$SKILL" 900 'probe' 'catalog' \
    || fail "t5[C01 AC5]: the skill omits the tool-probe-before-apply step (the deployed dev-boards lacks create_list/create_label — FRICTION 2026-10-31)"
  python3 "$TMP/win.py" --ci "$SKILL" 700 'create_rule' 'dev-boards' \
    || fail "t5[C01]: the skill does not route create_rule through dev-boards (present in the deployed surface)"
  grep -qE 'POST /api/boards/[^ ]*lists' "$SKILL" \
    || fail "t5[C01 AC5]: the raw-REST list-creation fallback recipe (POST /api/boards/:id/lists) is absent — the fallback is load-bearing, not theoretical"
  grep -qE 'POST /api/boards/[^ ]*labels' "$SKILL" \
    || fail "t5[C01 AC5]: the raw-REST label-creation fallback recipe (POST /api/boards/:id/labels) is absent"
  grep -qF 'WEKAN_TOKEN' "$SKILL" && grep -qF 'WEKAN_BASE_URL' "$SKILL" \
    || fail "t5[C01 AC5]: the REST fallback does not point at the wekan-api skill's human-shell credential convention (WEKAN_BASE_URL + WEKAN_TOKEN)"
  python3 "$TMP/win.py" --ci "$SKILL" 700 're-run' 'zero' \
    || fail "t5[C01 AC5]: the verify step is missing — re-collect the snapshot and re-run the engine expecting ZERO actions"
  python3 "$TMP/win.py" --ci "$SKILL" 1600 'inbox' 'never' 'planning' \
    || fail "t5[C01 AC3/AC5]: the skill does not pin the Inbox contract — ensured in Backlog, NEVER copied into Planning"
  python3 "$TMP/win.py" --ci "$SKILL" 1600 'inbox' 'bucket' \
    || fail "t5[C01 AC3/AC5]: the skill does not state that Inbox never receives a Bucket: label or rule pair"
  ok "t5[C01 AC5]: skill text pins dry-run-first, additive-only, case-insensitive/never-rename, tool-probe, REST fallback + credential convention, zero-action verify, Inbox contract"
fi

# --- t6: the command trio lands (generated + parses + discoverable) ------------
if want t6; then
  [ -f "$CMD_SRC" ] || fail "t6[C01]: $CMD_SRC missing — the slash command source is a C01 task"
  [ -f "$CMD_GEN" ] \
    || fail "t6[C01 AC6]: $CMD_GEN missing — sources and generated mirrors land together (rulesync generate); a source without its mirror is not shipped"
  if ! python3 - "$CMD_GEN" <<'PY'
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "generated command has no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
assert (fm.get("description") or "").strip(), "generated command frontmatter lacks a non-empty description"
assert "agent" not in fm or str(fm.get("agent") or "default") in ("", "default"), \
    f"the command names agent {fm.get('agent')!r} — C01 Tasks pin the DEFAULT agent (no agent: frontmatter)"
PY
  then fail "t6[C01]: the generated command does not parse to the default-agent contract (reason above)"; fi
  grep -qF '/wekan-board-provision' "$RULES_SRC" \
    || fail "t6[C01]: $RULES_SRC never names /wekan-board-provision — the commands-surface line makes the command discoverable; AGENTS.md regenerates from it"
  grep -qF '/wekan-board-provision' AGENTS.md \
    || fail "t6[C01 AC6]: AGENTS.md does not carry the command name — regenerate from the rules source (never hand-edit the mirror)"
  ok "t6[C01]: /wekan-board-provision source + generated command exist, parse (description present, default agent), and the rules source + AGENTS.md name it"
fi

# --- t7: every emitted rule carries swimlaneName: Planning (cross-fire guard) --
if want t7; then
  engine_guard "t7"
  run_engine t7 "$LIVE_FX" --format json || fail "t7: engine nonzero"
  if ! python3 - "$TMP/t7.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
rules = [a for a in got if a.get("action") == "create_rule"]
assert rules, "no create_rule actions emitted — the AC1 set expects 16; run t2 for the set diff"
for a in rules:
    tr = a.get("trigger") or {}
    if tr.get("swimlaneName") != "Planning":
        print(f"{a.get('title')}: trigger swimlaneName is {tr.get('swimlaneName')!r} — same-named lists in other swimlanes would cross-fire (RESEARCH F1)")
        sys.exit(1)
    if a.get("label") != f"Bucket: {tr.get('listName')}":
        print(f"{a.get('title')}: rule action label {a.get('label')!r} does not match its listName — a mispaired Bucket rule mislabels cards")
        sys.exit(1)
print(len(rules))
PY
  then fail "t7[C01 AC1/RESEARCH F1]: emitted rule records fail the swimlaneName/listName guards above"; fi
  ok "t7: every emitted rule carries the swimlaneName: Planning matcher and its own Bucket: <list> label"
fi

# --- t8: Inbox contract, both variants (AC3) -----------------------------------
if want t8; then
  engine_guard "t8"
  run_engine i1 "$LIVE_FX" --format json || fail "t8: engine nonzero on the live fixture"
  if ! python3 - "$TMP/i1.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
hits = [a for a in got if "inbox" in json.dumps(a, sort_keys=True).lower()]
if hits:
    print(f"with Inbox PRESENT in Backlog the engine still acts on it: {json.dumps(hits, ensure_ascii=False)}")
    sys.exit(1)
PY
  then fail "t8[C01 AC3]: Inbox-present variant must emit NO action for Inbox (no mirror, no Bucket label, no rule pair)"; fi
  run_engine i0 "$NOINBOX_FX" --format json || fail "t8: engine nonzero on the no-inbox variant"
  if ! python3 - "$TMP/i0.json" "$TMP/i1.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
key = lambda x: json.dumps(x, sort_keys=True)
delta = sorted(set(map(key, a)) - set(map(key, b)))
want = json.dumps({"action": "create_list", "title": "Inbox", "swimlane": "Backlog"}, sort_keys=True)
if delta != [want]:
    print(f"no-inbox variant must differ from the live plan by EXACTLY create_list(Inbox, Backlog); got delta {delta}")
    sys.exit(1)
bad = [x for x in a if "inbox" in key(x).lower() and key(x) != want]
if bad:
    print(f"Inbox appears in non-ensure actions: {bad}")
    sys.exit(1)
PY
  then fail "t8[C01 AC3]: Inbox-absent variant must emit exactly one create_list(Inbox, Backlog) and still never mirror/label/rule Inbox (reason above)"; fi
  ok "t8[C01 AC3]: Inbox present -> silent; absent -> exactly one Backlog create, never mirrored/labeled/ruled"
fi

# --- t9: the hand-managed skill's Model(s) sentence follows the vocabulary
#     generation (cf-106 C02 AC1/AC3; cf-178 C02/D18 re-pin) ----------------------
if want t9; then
  [ -f "$SKILL" ] || fail "t9[cf-106 C02]: $SKILL missing — the hand-managed provision skill is a landed surface (cf-90 C01)"
  cat >"$TMP/skillvocab.py" <<'PY'
# skills/wekan-board-provision/SKILL.md is hand-managed: it never regenerates, so
# a missed vocabulary place is a PERMANENT drift. Hence the pins are a closure
# check plus a posture sentence, not a presence grep.
# D18 (cf-178 C02) removed the Model(s) DEFAULT CHECK from this generation: the
# rule provisions four options and nothing arrives checked. Counting "Qwen Dense"
# citations was the previous generation's shape (three default-check sentences);
# this one must state the unchecked posture and must not state a default check.
import re, sys
text = open(sys.argv[1]).read()
if re.search(r"Qwen Dense[^\n]{0,40}default[- ]check", text, re.I) \
   or "Default selection: `Qwen Dense`" in text:
    print("the skill states a Model(s) default check — D18 removed it: the rule carries no checkItem "
          "extra, nothing arrives checked and the blank defaults govern"); sys.exit(1)
if "Qwen 27b" in text:
    print("the retired label is still in the hand-managed provision skill — it is a current-state "
          "surface with no alias sentence, so the sweep must reach it"); sys.exit(1)
hits = [m.group(0) for m in re.finditer(r"Model\(s\)[^\n]{0,90}", text)]
if not hits:
    print("no Model(s) citation left in the provision skill"); sys.exit(1)
if any("Next" in h for h in hits):
    print(f"a Model(s) citation gained a 'Next' option: {hits}"); sys.exit(1)
if not re.search(r"Model\(s\)[^\n]{0,10}\(4", text):
    print(f"the Model(s) four-item count is gone — the Model(s) checklist stays four items: {hits}"); sys.exit(1)
if not re.search(r"Model\(s\)[^\n]{0,60}\bunchecked\b", text):
    print("the Model(s) sentence no longer says the options arrive UNCHECKED — the checked state of the "
          "rule extras is exactly what this engine diffs, so the posture must read here (D18)"); sys.exit(1)
print("ok")
PY
  # Controls first: fabricated copies, one defect each, must FAIL — proving the
  # dev-facing pin below bites rather than passing by construction.
  python3 - "$SKILL" "$TMP/skill-checked.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Model(s) (4, arriving unchecked", "Model(s) (4, arriving pre-set", 1))
PY
  python3 "$TMP/skillvocab.py" "$TMP/skill-checked.md" >/dev/null 2>&1 \
    && fail "t9 control: a skill copy that lost the 'arriving unchecked' posture passed the pin — the posture arm is vacuous"
  python3 - "$SKILL" "$TMP/skill-defaultcheck.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Model(s) (4, arriving unchecked", "Model(s) (4, Qwen Dense default-checked", 1))
PY
  python3 "$TMP/skillvocab.py" "$TMP/skill-defaultcheck.md" >/dev/null 2>&1 \
    && fail "t9 control: a skill copy that re-added the Qwen Dense default check passed the pin — D18's ban is inert"
  python3 - "$SKILL" "$TMP/skill-27b.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Model(s) (4, arriving unchecked", "Model(s) (4, Qwen 27b included, arriving unchecked", 1))
PY
  python3 "$TMP/skillvocab.py" "$TMP/skill-27b.md" >/dev/null 2>&1 \
    && fail "t9 control: a skill copy carrying the retired 'Qwen 27b' label passed the pin — the retired-label ban is inert"
  python3 - "$SKILL" "$TMP/skill-fifth.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Model(s) (4,", "Model(s) (5,", 1))
PY
  python3 "$TMP/skillvocab.py" "$TMP/skill-fifth.md" >/dev/null 2>&1 \
    && fail "t9 control: a skill copy claiming a FIFTH Model(s) item passed the closure pin — AC3's four-option law is not enforced here"
  ok "t9[cf-178 C02 AC3 control]: the skill vocabulary pin fails a posture-stripped copy, a re-added default check, a retired-label copy and a fifth-item copy — the dev-facing pin below is non-vacuous"
  if ! python3 "$TMP/skillvocab.py" "$SKILL" >/dev/null 2>&1; then
    python3 "$TMP/skillvocab.py" "$SKILL" || fail "t9[cf-106 C02 AC1, re-pinned cf-178 C02/D18]: the hand-managed provision skill's Model(s) sentence is not this generation's (reason above; this skill never regenerates)"
  fi
  ok "t9[cf-106 C02 AC1/AC3, re-pinned cf-178 C02/D18]: the provision skill states the four Model(s) options arriving UNCHECKED with no default-check instruction, and the retired label stays out"
fi

# --- cf-140 C09: Awaiting Answers + Timeout provisioning (O3 = PROVISION BOTH) --

# --- p1: the no-awaiting-answers fixture emits EXACTLY the two ensures (AC1) --
if want p1; then
  engine_guard "p1"
  run_engine na "$NOAWAIT_FX" --format json || { cat "$TMP/na.err" >&2; fail "p1[cf-140 C09 AC1]: engine nonzero on the no-awaiting-answers fixture"; }
  if ! python3 - "$TMP/na.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
key = lambda a: json.dumps(a, sort_keys=True)
want = sorted([
    json.dumps({"action": "create_list", "title": "Awaiting Answers", "swimlane": "In Process"}, sort_keys=True),
    json.dumps({"action": "create_list", "title": "Timeout", "swimlane": "In Process"}, sort_keys=True),
])
norm = sorted(map(key, got))
if norm != want:
    print(f"the fully-provisioned-minus-the-two-lists fixture must emit EXACTLY the two In Process ensures and nothing else; got {len(got)}: {json.dumps(got, ensure_ascii=False)}")
    sys.exit(1)
# The Inbox contract's shape carries over: NO Bucket label and NO rule pair for
# either new list (they are not Planning-vocabulary lists).
dump = json.dumps(got, sort_keys=True).lower()
for name in ("awaiting answers", "timeout"):
    if f'"bucket: {name}"' in dump:
        print(f"a Bucket: {name} label was emitted — the ensure must never give the list a Bucket label"); sys.exit(1)
for a in got:
    if a.get("action") == "create_rule" and (a.get("trigger") or {}).get("listName", "").lower() in ("awaiting answers", "timeout"):
        print(f"a rule pair was emitted for {a['trigger']['listName']} — the ensure must never give the list a rule pair"); sys.exit(1)
    if a.get("action") == "create_list" and a.get("title").lower() in ("awaiting answers", "timeout") and a.get("swimlane") != "In Process":
        print(f"create_list for {a['title']} targeted {a['swimlane']!r} — the lists live in the In Process swimlane (the pause-state placement ruling)"); sys.exit(1)
print("exactly-two-ensures")
PY
  then fail "p1[cf-140 C09 AC1]: the no-awaiting-answers fixture did not emit exactly the two In Process ensure actions (reason above)"; fi
  # The text shape carries the raw-REST recipe leg the apply step needs
  # (deployed :v87-era catalogs lack create_list — the recipe is the realistic
  # path until the pin-bump deploy chain lands).
  run_engine nat "$NOAWAIT_FX" --format text || fail "p1: engine nonzero in text format on the no-awaiting-answers fixture"
  grep -qF 'create_list "Awaiting Answers" into In Process' "$TMP/nat.json" \
    || fail "p1[cf-140 C09 AC1]: the text rendering does not carry the Awaiting Answers create_list recipe line (the raw-REST fallback the human shell runs when the deployed catalog lacks create_list)"
  grep -qF 'create_list "Timeout" into In Process' "$TMP/nat.json" \
    || fail "p1[cf-140 C09 AC1]: the text rendering does not carry the Timeout create_list recipe line"
  ok "p1[cf-140 C09 AC1]: no-awaiting-answers fixture -> EXACTLY the two In Process create_list ensures (Awaiting Answers + Timeout), no Bucket label, no rule pair, raw-REST recipe lines present"
fi

# --- p2: the provisioned fixture -> zero actions for those legs (AC2) ---------
if want p2; then
  engine_guard "p2"
  run_engine prov "$PROV_FX" --format json || { cat "$TMP/prov.err" >&2; fail "p2[cf-140 C09 AC2]: engine nonzero on the awaiting-answers-provisioned fixture"; }
  if ! python3 - "$TMP/prov.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
if got:
    print(f"the provisioned fixture (both lists present) must emit ZERO actions — the zero-action re-run invariant for the new legs; got {len(got)}: {json.dumps(got, ensure_ascii=False)}")
    sys.exit(1)
print("zero")
PY
  then fail "p2[cf-140 C09 AC2]: the provisioned fixture produced actions above — the ensure legs must be idempotent (case-insensitive title match, never-rename)"; fi
  ok "p2[cf-140 C09 AC2]: provisioned fixture (Awaiting Answers + Timeout present in In Process) -> zero actions"
fi

# --- p3: regression — every current fixture's plan is byte-stable except the two new ensure lines (AC3) --
if want p3; then
  engine_guard "p3"
  run_engine reg "$LIVE_FX" --format json || fail "p3: engine nonzero on the live fixture"
  if ! python3 - "$TMP/reg.json" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))
key = lambda a: json.dumps(a, sort_keys=True)
# The pre-C09 recorded 29-action base (t2's set minus the two C09 ensures):
# 2 Planning create_list + 8 Bucket labels + 16 rules + 2 Provider labels +
# 1 Research: Parallel label. Provider/parallel colors mask exactly as t2 does.
base = []
for t in ("Outside Process", "Wekan"):
    base.append({"action": "create_list", "title": t, "swimlane": "Planning"})
for t in ("Context", "CICD", "Home Assistant", "Dev Env", "Research", "Features", "Outside Process", "Wekan"):
    base.append({"action": "create_label", "name": f"Bucket: {t}", "color": "darkgreen"})
    for at in ("createCard", "moveCard"):
        base.append({"action": "create_rule", "title": f"Bucket: {t} — {at}",
                    "trigger": {"activityType": at, "listName": t, "swimlaneName": "Planning"},
                    "label": f"Bucket: {t}"})
for name in ("Provider: API", "Provider: Local", "Research: Parallel"):
    base.append({"action": "create_label", "name": name, "color": None})
ensures = [
    {"action": "create_list", "title": "Awaiting Answers", "swimlane": "In Process"},
    {"action": "create_list", "title": "Timeout", "swimlane": "In Process"},
]
assert len(got) == 31, f"live plan grew to {len(got)} actions — the AC3 law is the base 29 plus EXACTLY the two new ensures"
masked = []
for a in got:
    a = dict(a)
    if a.get("action") == "create_label" and a.get("name") in ("Provider: API", "Provider: Local", "Research: Parallel"):
        c = a.get("color")
        assert isinstance(c, str) and c, f"{a.get('name')}: color {c!r} must be a non-empty string"
        a["color"] = None
    masked.append(a)
base_key = set(map(key, base))
got_key = [key(a) for a in masked]
for a in ensures:
    assert key(a) in got_key, f"the {a['title']} ensure is missing from the live plan"
leftover = [k for k in got_key if k not in base_key and k not in {key(a) for a in ensures}]
if leftover:
    print(f"non-base, non-ensure actions in the live plan — the old legs are not byte-stable: {json.dumps([json.loads(k) for k in leftover], ensure_ascii=False)}")
    sys.exit(1)
assert len(got_key) == len(set(got_key)) == 31, f"duplicate or missing actions: {len(got_key)}"
print("byte-stable")
PY
  then fail "p3[cf-140 C09 AC3]: the live fixture's plan is not byte-stable apart from the two new ensure lines (reason above)"; fi
  run_engine p3a "$NOAWAIT_FX" --format json || fail "p3: engine nonzero on the no-awaiting-answers fixture"
  run_engine p3b "$PROV_FX" --format json || fail "p3: engine nonzero on the provisioned fixture"
  if ! python3 - "$TMP/p3a.json" "$TMP/p3b.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
key = lambda x: json.dumps(x, sort_keys=True)
delta = sorted(set(map(key, a)) - set(map(key, b)))
want = sorted([
    json.dumps({"action": "create_list", "title": "Awaiting Answers", "swimlane": "In Process"}, sort_keys=True),
    json.dumps({"action": "create_list", "title": "Timeout", "swimlane": "In Process"}, sort_keys=True),
])
if delta != want:
    print(f"the two C09 fixtures must differ by EXACTLY the two ensure actions; got delta {delta}")
    sys.exit(1)
print("pair-delta")
PY
  then fail "p3[cf-140 C09 AC3]: the no-awaiting-answers vs provisioned fixture pair does not differ by exactly the two ensure actions (reason above)"; fi
  ok "p3[cf-140 C09 AC3]: live plan byte-stable apart from the two new ensure lines (31 = 29 + 2); the fixture pair differs by exactly those two"
fi

# --- p4: skill spec bullets + engine constants (AC4, AC6 drift controls) ------
if want p4; then
  engine_guard "p4"
  [ -f "$SKILL" ] || fail "p4[cf-140 C09]: $SKILL missing — the hand-managed provision skill is a landed surface"
  # Fabricated-drift controls first (AC6): a spec-bullet-stripped skill copy and
  # a constant-stripped engine copy must both fail their pins. At HEAD the
  # tokens are absent, the copies are no-ops, and the live pins redden first.
  python3 - "$SKILL" "$TMP/p4-skill-off.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Awaiting Answers", "Pending Answers"))
PY
  python3 "$TMP/win.py" --ci "$TMP/p4-skill-off.md" 1200 'awaiting answers' 'in process' >/dev/null 2>&1 \
    && fail "p4 control: a skill copy with every Awaiting Answers mention stripped still passed the spec-bullet pin — the pin is vacuous"
  python3 - "$ENGINE" "$TMP/p4-engine-off.py" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("AWAITING_ANSWERS_LIST", "PENDING_LIST"))
PY
  grep -q 'AWAITING_ANSWERS_LIST' "$TMP/p4-engine-off.py" \
    && fail "p4 control: an engine copy with the constant name stripped still passed — the constant pin is vacuous"
  python3 "$TMP/win.py" --ci "$SKILL" 1200 'awaiting answers' 'in process' \
    || fail "p4[cf-140 C09 AC4]: the skill spec is missing the Awaiting Answers bullet with its In Process placement (designed red until C09 dev lands the spec bullet)"
  python3 "$TMP/win.py" --ci "$SKILL" 1600 'awaiting answers' 'never' 'bucket' \
    || fail "p4[cf-140 C09 AC4]: the Awaiting Answers bullet does not state the never-mirrored / never-Bucket-labeled posture (the Inbox contract's shape)"
  python3 "$TMP/win.py" --ci "$SKILL" 1200 'timeout' 'in process' \
    || fail "p4[cf-140 C09 AC4]: the skill spec is missing the Timeout bullet with its In Process placement (O3 = provision both, ruled 2026-11-23)"
  grep -q 'AWAITING_ANSWERS_LIST' "$ENGINE" \
    || fail "p4[cf-140 C09 AC4]: scripts/provision-board.py is missing the AWAITING_ANSWERS_LIST constant beside INBOX_LIST (designed red until C09 dev lands it)"
  ok "p4[cf-140 C09 AC4/AC6]: the skill spec bullets (both lists, In Process, never-mirror/never-bucket posture) + the engine constant are present; the stripped-bullet and stripped-constant copies redden"
fi

# --- p5: the boards-skill In Process enumeration + degrade law (AC5) ---------
if want p5; then
  BD_SRC=".rulesync/skills/boards/SKILL.md"
  BD_GEN=".opencode/skills/boards/SKILL.md"
  # Fabricated-drift control: a copy with the enumeration token stripped must
  # fail the enumeration pin (the no-op-at-HEAD behavior matches p4).
  python3 - "$BD_SRC" "$TMP/p5-off.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("Awaiting Answers", "Awaiting Silence"))
PY
  python3 "$TMP/win.py" --ci "$TMP/p5-off.md" 2000 'swimlane holds' 'awaiting answers' 'timeout' >/dev/null 2>&1 \
    && fail "p5 control: a boards-skill copy with every Awaiting Answers mention stripped still passed the enumeration pin — the pin is vacuous"
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "p5: $f missing (harness fault)"
    python3 "$TMP/win.py" --ci "$f" 2000 'swimlane holds' 'awaiting answers' 'timeout' \
      || fail "p5[cf-140 C09 AC5]: $f's In Process enumeration does not name Awaiting Answers + Timeout in the same passage (designed red until C09 dev lands the enumeration + mirror regen)"
    python3 "$TMP/win.py" --ci "$f" 1600 'awaiting answers' 'reconciler' 'pickup' \
      || fail "p5[cf-140 C09 AC5]: $f does not state the ownership law — Awaiting Answers is a reconciler-owned pause list, never a pickup source"
    python3 "$TMP/win.py" --ci "$f" 1200 'awaiting-answers.jsonl' 'degrade' \
      || fail "p5[cf-140 C09 AC5]: $f does not carry the jsonl degrade law beside the enumeration (the awaiting-answers.jsonl row + card comment is the triage mechanism until the owner applies — a degrade, never a permanent design)"
    python3 "$TMP/win.py" --ci "$f" 1200 'walk never visits' 'awaiting answers' \
      || fail "p5[cf-140 C09 AC5]: $f's Card pickup walk text does not state that the walk never visits Awaiting Answers (the never-visit law covers both new lists)"
    grep -q 'still landing via the D22 follow-up card' "$f" \
      && fail "p5[cf-140 C09 AC5]: $f still carries the retired 'still landing via the D22 follow-up card' Timeout wording — the engine-ensure truth (owner-applied at C19) replaces it"
  done
  ok "p5[cf-140 C09 AC5]: the boards skill (source + mirror) In Process enumeration names both lists with the ownership law + the jsonl degrade law; the old Timeout wording is gone; the stripped copy reddens"
fi

printf 'PASS: board-provisioning engine/skill/command contract checks (%d ok)\n' "$checks"
