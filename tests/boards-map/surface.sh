#!/usr/bin/env bash
# AD-478 D02 boards parent slimming contract.
# Pins chunks/D02.md "## Tests" + AC1-AC5: .rulesync/skills/boards/SKILL.md
# becomes a Discovery MAP + generic laws + site-facts pointer contract
# (replacing ## Load order, the trailing ## Boards / ## Boards
# (dep-lane coord) sections, and the bulky ## Board facts), the dep-coord
# load set is addressed explicitly in the MAP, every boards-* subskill
# still opens "Load `boards` first", and the site-facts.schema.md and
# /wekan pointers are gated MAP rows.
#
# Q26 (owner, 2026-12-24, DECISIONS.md): the dep-coord boards load set is
# owned by another branch. This suite therefore pins NO resolution: it
# never asserts that boards-pickup/kickoff/lifecycle are added to, or
# carved out of, agent-dep-coord. It pins only that the MAP row names
# those three explicitly and that the MAP's Load cell agrees with the
# body list, whichever way the other branch lands it.
#
# Red posture: DESIGNED RED until D02 dev lands the MAP and slimming.
#
# Usage: bash tests/boards-map/surface.sh            # t1..t6
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/boards-map-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected t1..t6)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

SRC=".rulesync/skills/boards/SKILL.md"
GEN=".opencode/skills/boards/SKILL.md"
SUBS=(boards-pickup boards-kickoff boards-lifecycle boards-reconcile boards-intake)

cat >"$TMP/maplib.py" <<'PY'
import re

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
        if cells and cells[0].lower() in ("agent/stage", "role/stage", "trigger/path", "trigger", "agent", "role"):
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
    ids = []
    for tok in re.findall(r"`?/?(boards[-\w<>*]*)`?", cell):
        if tok and tok not in ids:
            ids.append(tok)
    return ids

def find_row(rows, agent):
    for row in rows:
        if agent in row[0]:
            return row
    return None
PY

# --- t1: Discovery MAP exists, Load order and trailing sections gone ---------
if want t1; then
  python3 - "$SRC" "$GEN" "$TMP/maplib.py" <<'PY' || fail "t1[D02 AC1]: ## Discovery MAP missing, ## Load order or a trailing ## Boards section remains, header is not five columns, or an agent row is missing"
import re, sys
exec(open(sys.argv[3]).read())
for path in sys.argv[1:3]:
    text = open(path, encoding="utf-8").read()
    if re.search(r"(?m)^## Load order", text):
        print(f"{path}: ## Load order still present"); sys.exit(1)
    if re.search(r"(?m)^## Boards\s*$", text) or re.search(r"(?m)^## Boards \(dep-lane coord\)", text):
        print(f"{path}: a trailing ## Boards section remains — its doctrine moves to boards-* homes first"); sys.exit(1)
    ok, info = header_ok(text)
    if not ok:
        print(f"{path}: {info}"); sys.exit(1)
    _, rows = parse_map(text)
    if not rows or len(rows) < 6:
        print(f"{path}: MAP has {len(rows) if rows else 0} data rows, want >= 6 (5 agents + site-facts + /wekan)"); sys.exit(1)
    for row in rows:
        if len(row) < 5 or any(not c for c in row[:5]):
            print(f"{path}: MAP row has <5 non-empty cells: {row}"); sys.exit(1)
    blob = " ".join(" ".join(r) for r in rows)
    for needle in ("agent-board-coord", "agent-variant-coord", "agent-board", "agent-card-reconcile", "agent-dep-coord", "site-facts.schema.md", "wekan"):
        if needle not in blob:
            print(f"{path}: MAP never mentions {needle}"); sys.exit(1)
PY
  ok "t1[D02 AC1]: ## Discovery MAP (5 columns) in source+mirror, ## Load order and both trailing ## Boards sections gone, rows for all five board agents + gated references"
fi

# --- t2: body lists agree with the MAP (dep-coord resolution-agnostic) -------
if want t2; then
  python3 - "$SRC" "$TMP/maplib.py" <<'PY' || fail "t2[D02 AC2]: a board agent's boards-family ## Skills set disagrees with its MAP row, or the dep-coord row does not explicitly address pickup/kickoff/lifecycle"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
AGENTS = ["agent-board-coord", "agent-variant-coord", "agent-board", "agent-card-reconcile", "agent-dep-coord"]
for agent in AGENTS:
    path = f".rulesync/subagents/{agent}.md"
    body = body_skills(path)
    if body is None:
        print(f"{path}: no ## Skills section"); sys.exit(1)
    fam = {i for i in body if i == "boards" or i.startswith("boards-")}
    row = find_row(rows, agent)
    if row is None:
        print(f"{path}: no MAP row names {agent}"); sys.exit(1)
    load = set(load_ids_from_cell(row[1]))
    if load != fam:
        print(f"{path}: MAP Load cell {sorted(load)} != body boards-family {sorted(fam)} — MAP and body must agree"); sys.exit(1)
    if agent in ("agent-board-coord", "agent-variant-coord"):
        for sub in ("boards-pickup", "boards-kickoff", "boards-lifecycle", "boards-reconcile"):
            if sub not in " ".join(row):
                print(f"{path}: coord MAP row does not address {sub}"); sys.exit(1)
    if agent == "agent-dep-coord":
        # Q26 is owned by another branch: assert only that the three
        # contested subskills are addressed in the row and the Load
        # cell mirrors the body — never which resolution was taken.
        for sub in ("boards-pickup", "boards-kickoff", "boards-lifecycle"):
            if sub not in " ".join(row):
                print(f"{path}: dep-coord MAP row does not address {sub} — the Q26 divergence must be visible, not silent"); sys.exit(1)
        if "boards" not in fam or "boards-reconcile" not in fam:
            print(f"{path}: dep-coord body lost /boards or /boards-reconcile (the settled core)"); sys.exit(1)
PY
  ok "t2[D02 AC2]: boards-family body sets equal their MAP rows; dep-coord row names pickup/kickoff/lifecycle and mirrors the body (either Q26 resolution passes)"
fi

# --- t3: generic laws + pointer contract kept; subskills open with the load --
if want t3; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "t3[D02 AC5]: ## Generic laws or ## Site-facts pointer contract lost, or a boards-* subskill no longer opens 'Load boards first'"
import re, sys, glob
for path in sys.argv[1:3]:
    text = open(path, encoding="utf-8").read()
    for h, pat in [("## Generic laws", r"Claim before anything else"), ("## Generic laws", r"Review is the final destination"),
                   ("## Generic laws", r"Labels are human-owned"), ("## Generic laws", r"No hard-coded site facts"),
                   ("## Site-facts pointer contract", r"identifiers only"), ("## Site-facts pointer contract", r"get_card_details"),
                   ("## Site-facts pointer contract", r"Absent file, absent entry")]:
        sec = re.search(rf"(?ms)^{re.escape(h)}.*?(?=^## |\Z)", text)
        if not sec or not re.search(pat, sec.group(0)):
            print(f"{path}: {h} missing or lost {pat!r}"); sys.exit(1)
for sub in ("boards-pickup", "boards-kickoff", "boards-lifecycle", "boards-reconcile", "boards-intake"):
    for root in (".rulesync/skills", ".opencode/skills"):
        text = open(f"{root}/{sub}/SKILL.md", encoding="utf-8").read()
        body = text.split("---", 2)[-1] if text.startswith("---") else text
        if "Load `boards` first, then this subskill." not in body[:1500]:
            print(f"{root}/{sub}/SKILL.md: no longer opens 'Load boards first, then this subskill'"); sys.exit(1)
PY
  ok "t3[D02 AC5]: Generic laws and site-facts pointer contract verbatim in source+mirror; all five boards-* subskills open 'Load boards first'"
fi

# --- t4: site-facts and /wekan rows are gated; hidden flags unchanged --------
if want t4; then
  python3 - "$SRC" "$TMP/maplib.py" <<'PY' || fail "t4[D02 AC4]: the site-facts.schema.md or /wekan gated row is missing, or hidden frontmatter changed"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
sf = [r for r in rows if "site-facts.schema.md" in " ".join(r)]
if not sf:
    print("no site-facts.schema.md MAP row"); sys.exit(1)
r = " ".join(sf[0])
if not re.search(r"read before|before any site-facts", r, re.I) or not re.search(r"absent|stop|fail loud", r, re.I):
    print("site-facts row lacks the read-before gate and the absent-file/entry/ID stops-the-run rule"); sys.exit(1)
wk = [r for r in rows if re.search(r"(?<![\w-])wekan(?![\w-])", " ".join(r)) and "skills/wekan/wekan-api/SKILL.md" in " ".join(r)]
if not wk:
    print("no /wekan -> skills/wekan/wekan-api/SKILL.md MAP row"); sys.exit(1)
r = " ".join(wk[0])
if not re.search(r"unclear|shape", r, re.I) or not re.search(r"dev-boards|before", r, re.I):
    print("/wekan row lacks the unclear-shape gate before a dev-boards call"); sys.exit(1)
for name in ["boards", "boards-pickup", "boards-kickoff", "boards-lifecycle", "boards-reconcile", "boards-intake"]:
    fm = open(f".rulesync/skills/{name}/SKILL.md", encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---", fm, re.S)
    if not m or f"name: {name}" not in m.group(1) or "disable-model-invocation: true" not in m.group(1) or 'autoinvoke: "false"' not in m.group(1):
        print(f"{name}: frontmatter name/hidden flags changed"); sys.exit(1)
PY
  ok "t4[D02 AC4]: site-facts.schema.md row is a read-before gate with fail-loud absence; /wekan row keeps the unclear-shape gate; hidden frontmatter unchanged"
fi

# --- t5: Board facts slimmed; doctrine preserved in owner homes --------------
if want t5; then
  python3 - "$SRC" <<'PY' || fail "t5[D02 AC3]: ## Board facts was not slimmed, doctrine was lost, or a 'Board facts' citer outside the parent + boards-* homes was not re-pinned"
import glob, os, re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^## Board facts.*?(?=^## |\Z)", text)
if m and len(m.group(0).splitlines()) > 8:
    print(f"## Board facts still {len(m.group(0).splitlines())} lines — slim to MAP rows citing owners, retaining only recorded bullets"); sys.exit(1)
allowed = {".rulesync/skills/boards/SKILL.md"} | {f".rulesync/skills/{s}/SKILL.md" for s in
             ("boards-pickup", "boards-kickoff", "boards-lifecycle", "boards-reconcile", "boards-intake")}
hits = []
for root, _, files in os.walk(".rulesync"):
    for fn in files:
        p = os.path.join(root, fn)
        try: t = open(p, encoding="utf-8", errors="ignore").read()
        except OSError: continue
        if "Board facts" in t and p not in allowed:
            hits.append(p)
if hits:
    print("'Board facts' still cited outside the parent + owner homes: " + ", ".join(sorted(hits))); sys.exit(1)
# Doctrine preservation: each needle must survive in a boards-* owner home,
# or in a retained (short) Board facts section in the parent.
homes = "".join(open(p, encoding="utf-8").read() for p in sorted(glob.glob(".rulesync/skills/boards-*/SKILL.md")))
for label, pat in {
    "sixteen custom fields": r"SIXTEEN|sixteen",
    "Services 13-folder set": r"backups.{0,80}dev.{0,80}gpu.{0,80}gpu-ai.{0,80}grow.{0,80}home.{0,80}infra",
    "Repo at-most-one": r"AT MOST ONE `Repo:`|at most one.{0,40}Repo:",
    "login-mint auth": r"login-mint",
    "Timeout dead-run destination": r"Timeout.{0,80}dead-run",
}.items():
    if not re.search(pat, homes, re.S | re.I) and not (m and re.search(pat, m.group(0), re.S | re.I)):
        print(f"Board-facts doctrine lost: {label}"); sys.exit(1)
_, rows = (None, None)
sec = re.search(r"(?ms)^## Discovery MAP.*?(?=^## |\Z)", text)
if not sec:
    print("no ## Discovery MAP to cite Board-facts owners"); sys.exit(1)
map_rows = [l for l in sec.group(0).splitlines() if l.lstrip().startswith("|")]
def topic_owner(topic, owners):
    return any(re.search(topic, r, re.I) and any(o in r for o in owners) for r in map_rows)
for topic, owners in [(r"\blists\b", ("boards-pickup",)), (r"\blabels\b", ("boards-pickup", "boards-lifecycle")),
                      (r"custom fields", ("boards-kickoff",)), (r"checklists", ("boards-lifecycle", "boards-kickoff"))]:
    if not topic_owner(topic, owners):
        print(f"MAP has no row citing {topic} to its owner {owners}"); sys.exit(1)
PY
  ok "t5[D02 AC3]: Board facts slimmed (heading gone or <=8 retained lines), doctrine preserved in owner homes, 'Board facts' citers confined to parent + boards-*, MAP cites each topic's owner"
fi

# --- t6: generated twin carries the MAP; host census empty --------------------
if want t6; then
  grep -q '## Discovery MAP' "$GEN" && ! grep -q '^## Load order' "$GEN" \
    && ! grep -qE '^## Boards(\s|$| \(dep-lane)' "$GEN" \
    || fail "t6[D02 AC5]: generated twin does not carry the MAP or still carries Load order / trailing Boards sections"
  hits=$(grep -rn 'spencerslab\.com\|scifi\.farm' .rulesync/skills/boards* 2>/dev/null || true)
  [ -z "$hits" ] || fail "t6[D02]: host literals remain in boards*/ skills: $hits"
  ok "t6[D02 AC5]: generated twin carries the MAP with no Load order / trailing sections; no host literals in boards*"
fi

printf 'PASS: boards-map checks (%d ok)\n' "$checks"