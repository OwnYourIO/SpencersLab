#!/usr/bin/env bash
# AD-478 D04 wekan Discovery MAP contract.
# Pins chunks/D04.md "## Tests" + AC1-AC4: skills/wekan/SKILL.md (hand-written)
# becomes a five-column Discovery MAP of exact read paths (replacing ## Router
# with bare filenames), each mirrored document keeps its gate, subtree and
# handoff proof, the intake contract gains the read-attestation, and the three
# mirrored documents stay demoted reference documents (no frontmatter, no
# loadable skills, no top-level skills/wekan-*). wekan stays auto-selectable
# (Q27, owner-confirmed 2026-12-24).
#
# Red posture: DESIGNED RED until D04 dev lands the MAP and attestation.
#
# Usage: bash tests/wekan-map/surface.sh            # t1..t5
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/wekan-map-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

PARENT="skills/wekan/SKILL.md"
SOURCES=(wekan-mcp wekan-api wekan-board-provision)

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
        if cells and cells[0].lower() in ("trigger", "work on", "work"):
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
            if len(cells) >= 5 and "gate" in cells and "proof" in cells and ("read" in cells[1] or "load" in cells[1]):
                return True, cells
            return False, f"header {cells} is not five columns with Read, Gate, Reference subtree, Proof"
    return False, "no table header row"
PY

# --- t1: Discovery MAP with exact read paths, no bare filenames -------------
if want t1; then
  python3 - "$PARENT" "$TMP/maplib.py" <<'PY' || fail "t1[D04 AC1]: ## Discovery MAP missing, ## Router remains, header is not five columns, or a row lacks its exact read path"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
if re.search(r"(?m)^## Router", text):
    print("## Router still present"); sys.exit(1)
ok, info = header_ok(text)
if not ok:
    print(info); sys.exit(1)
sec, rows = parse_map(text)
if not rows or len(rows) < 3:
    print(f"MAP has {len(rows) if rows else 0} rows, want 3 (one per mirrored source)"); sys.exit(1)
for row in rows:
    if len(row) < 5 or any(not c for c in row[:5]):
        print(f"MAP row has <5 non-empty cells: {row}"); sys.exit(1)
for src in ("wekan-mcp", "wekan-api", "wekan-board-provision"):
    hit = [r for r in rows if f"skills/wekan/{src}/SKILL.md" in r[1]]
    if not hit:
        print(f"no MAP row reads skills/wekan/{src}/SKILL.md in its Read column"); sys.exit(1)
    if re.search(rf"(?<![\w/]){src}/SKILL\.md", sec):
        print(f"bare {src}/SKILL.md filename remains in the MAP — exact paths only"); sys.exit(1)
PY
  ok "t1[D04 AC1]: ## Discovery MAP (5 columns) with exact skills/wekan/<source>/SKILL.md read paths; ## Router and bare filenames gone"
fi

# --- t2: gates, subtrees and proofs per row -----------------------------------
if want t2; then
  python3 - "$PARENT" "$TMP/maplib.py" <<'PY' || fail "t2[D04 AC2]: a row lacks its gate, its references//scripts/ subtree, or its call-shape proof"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
def row_for(src):
    hits = [r for r in rows if f"skills/wekan/{src}/SKILL.md" in r[1]]
    return " ".join(hits[0]) if hits else None
checks = [
    ("wekan-mcp", r"first `?dev-boards`? call|before the first", r"call-shapes\.md", r"reconcile-context\.md", r"references/"),
    ("wekan-api", r"REST|server-internals|unclear", r"references/", r"scripts/", r"references/"),
    ("wekan-board-provision", r"provisioning only|only for provisioning", r"checklist-backfill-runbook\.md", r"references/", r"references/"),
]
for src, gate, sub1, sub2, _ in checks:
    r = row_for(src)
    if r is None:
        print(f"no row for {src}"); sys.exit(1)
    if not re.search(gate, r, re.I):
        print(f"{src}: gate missing ({gate})"); sys.exit(1)
    if not re.search(sub1, r) or not re.search(sub2, r):
        print(f"{src}: subtree rows missing ({sub1}, {sub2})"); sys.exit(1)
    if not re.search(r"call-shape", r, re.I) or not re.search(r"handoff|RESULT", r):
        print(f"{src}: proof must cite a call-shape fact from the file read, in the handoff/RESULT"); sys.exit(1)
PY
  ok "t2[D04 AC2]: every row carries its gate (mcp: first dev-boards call; api: REST/internals only; provision: provisioning only), its subtree and a call-shape proof"
fi

# --- t3: intake read-attestation + the D02 unclear-shape gate survives -------
if want t3; then
  python3 - <<'PY' || fail "t3[D04 AC3]: the intake read-attestation is missing, or the /wekan unclear-shape gate vanished from boards + boards-*"
import re, glob, sys
intake = open(".rulesync/skills/boards-intake/SKILL.md", encoding="utf-8").read()
m = re.search(r"(?ms)^## Working the board.*?(?=^## |\Z)", intake)
if not m:
    print("boards-intake has no ## Working the board section"); sys.exit(1)
sec = m.group(0)
if not re.search(r"read[- ]attestation", sec, re.I) or not re.search(r"call-shape", sec, re.I) or not re.search(r"mirrored", sec, re.I) or not re.search(r"handoff|RESULT", sec):
    print("Working the board does not require citing a call-shape fact from a mirrored file used, in the handoff/RESULT"); sys.exit(1)
if re.search(r"new (field|permission)|add a field", sec, re.I) and "existing" not in sec.lower():
    print("attestation must ride existing handoff/RESULT fields only"); sys.exit(1)
blob = "\n".join(open(p, encoding="utf-8").read() for p in
                 [".rulesync/skills/boards/SKILL.md"] + sorted(glob.glob(".rulesync/skills/boards-*/SKILL.md")))
if not re.search(r"unclear", blob, re.I) or "skills/wekan/wekan-api/SKILL.md" not in blob or not re.search(r"/wekan", blob):
    print("the /wekan -> wekan-api unclear-shape gate is gone from boards + boards-*"); sys.exit(1)
PY
  ok "t3[D04 AC3]: intake Working the board requires the read-attestation; the /wekan unclear-shape gate survives in boards/boards-*"
fi

# --- t4: /wekan pinned in both bodies; command reads the exact path ----------
if want t4; then
  python3 - <<'PY' || fail "t4[D04 AC3]: /wekan is not pinned in agent-board/agent-card-reconcile, or the provision command does not read the exact mirrored path"
import re, sys
for path in (".rulesync/subagents/agent-board.md", ".rulesync/subagents/agent-card-reconcile.md"):
    text = open(path, encoding="utf-8").read()
    m = re.search(r"(?ms)^## Skills.*?(?=^## |\Z)", text)
    if not m or not re.search(r"(?m)^\s*/wekan\s*$", m.group(0)):
        print(f"{path}: ## Skills does not pin /wekan"); sys.exit(1)
cmd = open(".rulesync/commands/wekan-board-provision.md", encoding="utf-8").read()
if "/wekan" not in cmd or "skills/wekan/wekan-board-provision/SKILL.md" not in cmd:
    print("wekan-board-provision command does not load /wekan and read the exact mirrored path"); sys.exit(1)
parent = open("skills/wekan/SKILL.md", encoding="utf-8").read()
for h, pat in [("## Servers and tiers", r"dev-boards"), ("## Mechanics vs. process", r"boards-pickup")]:
    sec = re.search(rf"(?ms)^{re.escape(h)}.*?(?=^## |\Z)", parent)
    if not sec or not re.search(pat, sec.group(0)):
        print(f"wekan parent lost {h} — Servers/tiers and Mechanics-vs-process stay verbatim"); sys.exit(1)
PY
  ok "t4[D04 AC3]: /wekan pinned in both agent bodies; provision command reads the exact path; Servers/tiers + Mechanics-vs-process kept"
fi

# --- t5: mirrored documents stay demoted; wekan stays auto-selectable -------
if want t5; then
  python3 - "${SOURCES[@]}" <<'PY' || fail "t5[D04 AC4]: a mirrored SKILL.md gained frontmatter, a loadable skill was created, or wekan gained a hidden flag"
import os, re, sys
for src in sys.argv[1:]:
    text = open(f"skills/wekan/{src}/SKILL.md", encoding="utf-8").read()
    if text.startswith("---") or re.search(r"(?m)^name:\s", text[:400]):
        print(f"skills/wekan/{src}/SKILL.md carries skill frontmatter — mirrored documents stay demoted"); sys.exit(1)
    if not text.lstrip().startswith("#"):
        print(f"skills/wekan/{src}/SKILL.md does not open with a plain heading"); sys.exit(1)
    if os.path.isdir(f"skills/{src}") or os.path.isdir(f".rulesync/skills/{src}"):
        print(f"top-level {src} directory resurrected — the fold removed the entry points"); sys.exit(1)
fm = re.match(r"^---\n(.*?)\n---", open("skills/wekan/SKILL.md", encoding="utf-8").read(), re.S)
if fm and re.search(r"autoinvoke|disable-model-invocation", fm.group(1)):
    print("skills/wekan/SKILL.md gained a hidden flag — Q27 keeps wekan auto-selectable"); sys.exit(1)
PY
  ok "t5[D04 AC4]: mirrored SKILL.md files have no frontmatter, no top-level wekan-* entry points exist, wekan stays auto-selectable"
fi

printf 'PASS: wekan-map checks (%d ok)\n' "$checks"