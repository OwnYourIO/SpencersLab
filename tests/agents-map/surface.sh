#!/usr/bin/env bash
# AD-478 D01 agents parent Discovery MAP contract.
# Pins chunks/D01.md "## Tests" + AC1-AC5: .rulesync/skills/agents/SKILL.md
# carries a role-keyed five-column Discovery MAP (replacing ## Load order),
# every MAP load ID resolves with name == directory and the hidden
# frontmatter unchanged, every agent body's ## Skills list agrees with its
# MAP row (agents-family set, modulo template wildcards and the named
# carve-outs for agent-board / agent-card-reconcile), the lone
# references/opencode-global.md pointer is a gated MAP row and stays a
# reference, and no nesting / force-load flag / @skill link / plugin /
# permission row was invented. The substantive contract below the MAP
# (plan folders, files-are-the-bus, question channel, committers' laws,
# RESULT) is unchanged.
#
# Red posture: DESIGNED RED until D01 dev lands the MAP. The MAP is a
# prompt, not a mechanism (RESEARCH.md section 5): this suite pins that
# the MAP and the enforcement surface (agent-body ## Skills lists)
# agree, whichever way a divergence is resolved (body fixed, or the
# divergence recorded as a carve-out in the MAP row).
#
# Usage: bash tests/agents-map/surface.sh            # t1..t6
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/agents-map-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected t1..t6)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

SRC=".rulesync/skills/agents/SKILL.md"
GEN=".opencode/skills/agents/SKILL.md"

# Shared MAP parser: extracts the ## Discovery MAP table and the
# ## Skills list of an agent body. Written once, sourced by each arm.
cat >"$TMP/maplib.py" <<'PY'
import re, sys

def section(text, heading):
    m = re.search(rf"(?ms)^## {re.escape(heading)}.*?(?=^## |\Z)", text)
    return m.group(0) if m else None

def parse_map(text):
    sec = section(text, "Discovery MAP")
    if sec is None:
        return None, None
    rows = []
    for line in sec.splitlines():
        if not line.lstrip().startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cells):
            continue
        if cells and cells[0].lower() in ("role/stage", "agent/stage", "trigger/path", "trigger", "role", "agent"):
            continue
        rows.append(cells)
    return sec, rows

def header_ok(text):
    sec = section(text, "Discovery MAP")
    if sec is None:
        return False, "no ## Discovery MAP"
    for line in sec.splitlines():
        if line.lstrip().startswith("|") and "---" not in line:
            cells = [c.strip().lower() for c in line.strip().strip("|").split("|")]
            if len(cells) >= 5 and "gate" in cells and "proof" in cells and ("load" in cells[1] or "read" in cells[1]):
                return True, cells
            return False, f"header {cells} is not five columns with Load/Read, Gate, Proof"
    return False, "no table header row"

def body_skills(path):
    text = open(path, encoding="utf-8").read()
    sec = section(text, "Skills")
    if sec is None:
        return None
    uncond = set()
    for line in sec.splitlines():
        m = re.fullmatch(r"\s*/([a-z0-9][a-z0-9-]*)\s*", line)
        if m:
            uncond.add(m.group(1))
    return uncond

def load_ids_from_cell(cell):
    # Exact IDs only; template tokens (agents-role-<role>, agents-*, ...)
    # are returned as-is so the caller can treat them as wildcards.
    ids = []
    for tok in re.findall(r"`?/?(agents[-\w<>*]*)`?", cell):
        if tok and tok not in ids:
            ids.append(tok)
    return ids

def is_wildcard(tok):
    return "<" in tok or tok.endswith("*")

def find_row(rows, agent, role_skill):
    # Most specific first: filename in first cell, then role skill, then role word.
    for row in rows:
        if agent in row[0]:
            return row
    for row in rows:
        if role_skill in row[1] or role_skill in " ".join(row):
            return row
    return None
PY

# --- t1: Discovery MAP exists, Load order gone, every role has a row ---------
if want t1; then
  python3 - "$SRC" "$GEN" "$TMP/maplib.py" <<'PY' || fail "t1[D01 AC1]: ## Discovery MAP missing, ## Load order remains, header is not five columns, or a role row is missing"
import re, sys
exec(open(sys.argv[3]).read())
for path in sys.argv[1:3]:
    text = open(path, encoding="utf-8").read()
    if re.search(r"(?m)^## Load order", text):
        print(f"{path}: ## Load order still present"); sys.exit(1)
    ok, info = header_ok(text)
    if not ok:
        print(f"{path}: {info}"); sys.exit(1)
    sec, rows = parse_map(text)
    if not rows or len(rows) < 12:
        print(f"{path}: MAP has {len(rows) if rows else 0} data rows, want >= 12 (every role + board-runs + opencode-global)"); sys.exit(1)
    for row in rows:
        if len(row) < 5 or any(not c for c in row[:5]):
            print(f"{path}: MAP row has <5 non-empty cells: {row}"); sys.exit(1)
    blob = " ".join(" ".join(r) for r in rows).lower()
    for needle in ("agent-coord",
                   "agents-role-plan", "agents-role-dev",
                   "agents-role-review", "agents-role-deploy", "agents-role-research",
                   "agents-role-explore", "agents-role-fuser", "agents-role-dependency",
                   "agent-board", "agent-card-reconcile", "boards", "opencode-global"):
        if needle not in blob:
            print(f"{path}: MAP never mentions {needle}"); sys.exit(1)
    # AD-504 C01: exactly one coord row — the three former coord names are
    # retired and must not appear as MAP rows.
    coord_rows = [r for r in rows if r and r[0].strip().strip("`") == "agent-coord"]
    if len(coord_rows) != 1:
        print(f"{path}: want exactly one agent-coord MAP row, found {len(coord_rows)}"); sys.exit(1)
    for retired in ("agent-board-coord", "agent-variant-coord", "agent-dep-coord"):
        if retired in blob:
            print(f"{path}: MAP still mentions retired coord name {retired}"); sys.exit(1)
PY
  ok "t1[D01 AC1, re-pinned AD-504 C04]: ## Discovery MAP (5 columns) in source+mirror, ## Load order gone, rows for every role + board-runs + opencode-global; agent-test row gone with the agent"
fi

# --- t2: every MAP load ID resolves, name == directory, hidden flags ---------
if want t2; then
  python3 - "$SRC" "$TMP/maplib.py" <<'PY' || fail "t2[D01 AC2]: a MAP load ID does not resolve to .rulesync/skills/<id>/SKILL.md with name == directory and hidden flags"
import os, re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
ids = set()
for row in rows:
    for tok in load_ids_from_cell(row[1]):
        if not is_wildcard(tok):
            ids.add(tok)
core = {"agents", "agents-kickoff", "agents-models", "agents-model-map",
        "agents-gates", "agents-push-pr"} | {f"agents-role-{r}" for r in
        ("coord", "plan", "dev", "review", "deploy", "research",
         "explore", "fuser", "dependency")}
missing = sorted(core - ids)
if missing:
    print("MAP Load cells do not name the core set: " + ", ".join(missing)); sys.exit(1)
for sid in sorted(ids):
    p = f".rulesync/skills/{sid}/SKILL.md"
    try: fm = open(p, encoding="utf-8").read()
    except FileNotFoundError:
        print(f"{p} missing"); sys.exit(1)
    m = re.match(r"^---\n(.*?)\n---", fm, re.S)
    if not m or f"name: {sid}" not in m.group(1):
        print(f"{p}: frontmatter name != directory {sid!r}"); sys.exit(1)
    if "disable-model-invocation: true" not in m.group(1) or 'autoinvoke: "false"' not in m.group(1):
        print(f"{p}: hidden flags (disable-model-invocation + autoinvoke) not both present"); sys.exit(1)
if os.path.exists(".rulesync/skills/agents-opencode") or os.path.exists(".opencode/skills/agents-opencode"):
    print("agents-opencode skill exists — opencode-global.md stays a reference, not a skill"); sys.exit(1)
PY
  ok "t2[D01 AC2]: every MAP load ID resolves with name == directory and hidden flags; core set present; no agents-opencode skill"
fi

# --- t3: agent-body ## Skills agrees with its MAP row (agents-family) --------
if want t3; then
  python3 - "$SRC" "$TMP/maplib.py" <<'PY' || fail "t3[D01 AC3]: an agent body's ## Skills list disagrees with its MAP row (agents-family), or a no-agents-parent carve-out is unexplained"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
# (agent file, role skill or None, family filter)
AGENTS = [
    ("agent-coord", "agents-role-coord"),
    ("agent-plan", "agents-role-plan"),
    ("agent-dev", "agents-role-dev"),
    ("agent-review", "agents-role-review"),
    ("agent-deploy", "agents-role-deploy"),
    ("agent-research", "agents-role-research"),
    ("agent-explore", "agents-role-explore"),
    ("agent-fuser", "agents-role-fuser"),
    ("agent-board", None),
    ("agent-card-reconcile", "agents-model-map"),
]
for agent, role_skill in AGENTS:
    path = f".rulesync/subagents/{agent}.md"
    body = body_skills(path)
    if body is None:
        print(f"{path}: no ## Skills section"); sys.exit(1)
    fam = {i for i in body if i == "agents" or i.startswith("agents-")}
    row = find_row(rows, agent, role_skill) if role_skill else find_row(rows, agent, "")
    if row is None:
        print(f"{path}: no MAP row names {agent}"); sys.exit(1)
    load = load_ids_from_cell(row[1])
    wild = [t for t in load if is_wildcard(t)]
    exact = {t for t in load if not is_wildcard(t)}
    def covered_by_wild(tok):
        return any((w.replace("<role>", "").replace("*", "") and tok.startswith(w.replace("<role>", "").replace("*", ""))) for w in wild)
    for b in sorted(fam):
        if b not in exact and not covered_by_wild(b):
            print(f"{path}: body loads /{b} but its MAP row Load cell does not"); sys.exit(1)
    for e in sorted(exact):
        if e not in fam:
            print(f"{path}: MAP row Load cell names {e} but the body does not load it"); sys.exit(1)
    if "agents" not in fam:
        if not re.search(r"carve|owns no plan folder|no plan folder|no `?agents`? parent|loads no", " ".join(row), re.I):
            print(f"{path}: body loads no /agents parent and its MAP row gives no carve-out reason"); sys.exit(1)
    if role_skill and role_skill not in fam:
        print(f"{path}: body does not load its own {role_skill}"); sys.exit(1)
PY
  python3 - <<'PY' || fail "t3[AD-504 C03]: agent-dep-mgr is not deleted or agent-review does not carry the review-dependency duty"
import os, sys
if os.path.exists(".rulesync/subagents/agent-dep-mgr.md") or os.path.exists(".opencode/agents/agent-dep-mgr.md"):
    print("agent-dep-mgr source or mirror still present"); sys.exit(1)
body = open(".rulesync/subagents/agent-review.md").read()
if "review-dependency" not in body or "/agents-role-dependency" not in body:
    print("agent-review body lacks the review-dependency duty or its dependency load"); sys.exit(1)
PY
  ok "t3[D01 AC3]: every agent body's agents-family ## Skills set equals its MAP row (template wildcards allowed); board/reconcile carve-outs explained in the row"
fi

# --- t4: opencode-global.md is a gated MAP row, still a reference ------------
if want t4; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "t4[D01 AC4]: references/opencode-global.md is not a gated MAP row with a proof, or it was promoted to a skill"
import re, sys
for path in sys.argv[1:3]:
    text = open(path, encoding="utf-8").read()
    m = re.search(r"(?ms)^## Discovery MAP.*?(?=^## |\Z)", text)
    if not m or "references/opencode-global.md" not in m.group(0):
        print(f"{path}: MAP has no references/opencode-global.md row"); sys.exit(1)
    row = [l for l in m.group(0).splitlines() if "opencode-global.md" in l and l.lstrip().startswith("|")]
    if not row:
        print(f"{path}: opencode-global.md is not a MAP table row"); sys.exit(1)
    r = row[0]
    if not re.search(r"read before|before answering|before any", r, re.I) or not re.search(r"global-config|machine-global|global `?opencode`?", r, re.I):
        print(f"{path}: opencode-global row lacks the read-before-answering gate on global-config questions"); sys.exit(1)
    if not re.search(r"RESULT|handoff|cite", r, re.I):
        print(f"{path}: opencode-global row names no proof (fact cited in RESULT/handoff)"); sys.exit(1)
    if "## Standalone role-*" not in text or "role-dev" not in text:
        print(f"{path}: ## Standalone role-* pointer missing — standalone role-* stay un-baked, Q2/Q23"); sys.exit(1)
PY
  [ -f .rulesync/skills/agents/references/opencode-global.md ] \
    || fail "t4[D01 AC4]: references/opencode-global.md missing — it stays a reference file"
  ok "t4[D01 AC4]: opencode-global.md is a gated, proof-named MAP row in source+mirror and stays a reference; Standalone role-* pointer kept"
fi

# --- t5: no force mechanism was invented --------------------------------------
if want t5; then
  python3 - "$SRC" <<'PY' || fail "t5[D01 AC5]: a nesting, force-load flag, @skill link or plugin was introduced"
import os, re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.match(r"^---\n(.*?)\n---", text, re.S)
if m and re.search(r"force[-_ ]?load|load-also|depends-on|depends_on", m.group(1), re.I):
    print("agents frontmatter carries a force-load / dependency flag — none exists in OpenCode"); sys.exit(1)
if re.search(r"@(?:agents|skill)[\w-]*", text):
    print("agents/SKILL.md carries an @skill force-load link"); sys.exit(1)
extra = [d for d in sorted(os.listdir(".rulesync/skills/agents")) if os.path.isdir(f".rulesync/skills/agents/{d}") and d != "references"]
if extra:
    print(f"nested subdirectories under .rulesync/skills/agents/: {extra} — flat siblings only"); sys.exit(1)
PY
  grep -q '## Discovery MAP' "$GEN" && ! grep -q '^## Load order' "$GEN" \
    || fail "t5[D01 AC5]: generated twin .opencode/skills/agents/SKILL.md does not carry the MAP"
  ok "t5[D01 AC5]: no nesting, force-load flag, @skill link or new subdirectory; generated twin carries the MAP"
fi

# --- t6: the contract below the MAP is intact ----------------------------------
if want t6; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "t6[D01 AC5]: a contract section below the MAP is missing or moved"
import re, sys
order = ["## Discovery MAP", "## Plan folders", "## Files are the bus",
         "## Question channel", "## Committers' laws", "## RESULT block"]
needles = {"read order": r"Files are the bus", "trailer law": r"interpret-trailers",
           "question channel table": r"Question channel", "RESULT schema": r"^## RESULT block"}
for path in sys.argv[1:3]:
    text = open(path, encoding="utf-8").read()
    pos = []
    for h in order:
        i = text.find(h)
        if i < 0:
            print(f"{path}: missing section {h}"); sys.exit(1)
        pos.append(i)
    if pos != sorted(pos):
        print(f"{path}: contract sections out of order after the MAP"); sys.exit(1)
    for label, pat in needles.items():
        if not re.search(pat, text, re.M):
            print(f"{path}: lost the {label}"); sys.exit(1)
PY
  ok "t6[D01 AC5]: Plan folders, Files are the bus, Question channel, Committers' laws and RESULT block survive in order below the MAP (source+mirror)"
fi

printf 'PASS: agents-map checks (%d ok)\n' "$checks"