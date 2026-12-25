#!/usr/bin/env bash
# AD-478 D03 cicd Discovery MAP contract.
# Pins chunks/D03.md "## Tests" + AC1-AC5: skills/cicd/SKILL.md (hand-written,
# no rulesync twin) becomes a five-column Discovery MAP (replacing ## Router)
# plus the pairing rule, the helm subskill's references/ deep-dives become
# read-before steps at their workflow points, and the three non-helm cicd-*
# subskills become path-conditional MUST-loads in six agent bodies. cicd and
# every cicd-* stay auto-selectable (Q27, owner-confirmed 2026-12-24): no
# autoinvoke / disable-model-invocation flag is added anywhere.
#
# Red posture: DESIGNED RED until D03 dev lands the MAP, gates and
# conditionals. Pinning all four cicd-* unconditionally would be a failure
# here, not a safe default — every domain skill is reached by its path.
#
# Usage: bash tests/cicd-map/surface.sh            # t1..t6
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/cicd-map-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected t1..t6)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

PARENT="skills/cicd/SKILL.md"
HELM="skills/cicd-helm-chart-creation/SKILL.md"
SIX=(agent-dev agent-plan agent-review agent-deploy dev admin)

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
        if cells and cells[0].lower() in ("trigger/path", "trigger", "work on", "work"):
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

def skills_section(path):
    text = open(path, encoding="utf-8").read()
    return section(text, "Skills")
PY

# --- t1: Discovery MAP + pairing rule, Router gone ---------------------------
if want t1; then
  python3 - "$PARENT" "$TMP/maplib.py" <<'PY' || fail "t1[D03 AC1]: ## Discovery MAP missing, ## Router remains, header is not five columns, a trigger row is missing, or the pairing rule is unstated"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
if re.search(r"(?m)^## Router", text):
    print("## Router still present"); sys.exit(1)
ok, info = header_ok(text)
if not ok:
    print(info); sys.exit(1)
_, rows = parse_map(text)
if not rows or len(rows) < 5:
    print(f"MAP has {len(rows) if rows else 0} rows, want >= 5 (4 triggers + expectations.md)"); sys.exit(1)
for row in rows:
    if len(row) < 5 or any(not c for c in row[:5]):
        print(f"MAP row has <5 non-empty cells: {row}"); sys.exit(1)
blob = " ".join(" ".join(r) for r in rows)
for needle in ("charts/", "containers/", "renovate.json", "Release Notes", "references/expectations.md"):
    if needle not in blob:
        print(f"MAP never mentions {needle}"); sys.exit(1)
low = text.lower()
if "pair" not in low or "alone" not in low or "incomplete" not in low:
    print("pairing rule unstated — loading cicd alone must be named incomplete"); sys.exit(1)
PY
  ok "t1[D03 AC1]: ## Discovery MAP (5 columns, 4 triggers + expectations.md) replaces ## Router; pairing rule stated"
fi

# --- t2: MAP load IDs resolve to flat cicd-* siblings, mapped correctly -----
if want t2; then
  python3 - "$PARENT" "$TMP/maplib.py" <<'PY' || fail "t2[D03 AC1]: a MAP row maps a trigger to the wrong cicd-* ID or a cicd-* sibling is missing/misnamed"
import re, sys
exec(open(sys.argv[2]).read())
text = open(sys.argv[1], encoding="utf-8").read()
_, rows = parse_map(text)
want_map = [("charts/", "cicd-helm-chart-creation"), ("containers/", "cicd-container-creation"),
            ("renovate.json", "cicd-dependency-management"), ("release notes", "cicd-renovate-changelog")]
for trigger, sid in want_map:
    hit = [r for r in rows if trigger in " ".join(r).lower() and sid in r[1]]
    if not hit:
        print(f"no MAP row maps {trigger!r} to {sid} in its Load cell"); sys.exit(1)
exp = [r for r in rows if "references/expectations.md" in " ".join(r)]
if not exp or not re.search(r"read before|before adding", " ".join(exp[0]), re.I):
    print("expectations.md row lacks its read-before gate (before adding a chart/container/dependency rule)"); sys.exit(1)
for sid in ("cicd", "cicd-helm-chart-creation", "cicd-container-creation", "cicd-dependency-management", "cicd-renovate-changelog"):
    fm = open(f"skills/{sid}/SKILL.md", encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---", fm, re.S)
    if not m or f"name: {sid}" not in m.group(1):
        print(f"skills/{sid}/SKILL.md frontmatter name != {sid!r}"); sys.exit(1)
PY
  ok "t2[D03 AC1]: each trigger maps to its flat cicd-* sibling in the Load cell; expectations.md row carries its read-before gate"
fi

# --- t3: six bodies carry path-conditional MUST-loads only -------------------
if want t3; then
  python3 - "$TMP/maplib.py" "${SIX[@]}" <<'PY' || fail "t3[D03 AC3]: a body lacks a conditional, pins a non-helm cicd-* unconditionally, or agent-dep-mgr was changed"
import re, sys
exec(open(sys.argv[1]).read())
six = sys.argv[2:]
def lines_with(sec, sid):
    return [l for l in sec.splitlines() if f"/{sid}" in l]
for agent in six:
    path = f".rulesync/subagents/{agent}.md"
    sec = skills_section(path)
    if sec is None:
        print(f"{path}: no ## Skills section"); sys.exit(1)
    uncond = {m.group(1) for l in sec.splitlines() if (m := re.fullmatch(r"\s*/([a-z0-9][a-z0-9-]*)\s*", l))}
    if "cicd" not in uncond or "cicd-helm-chart-creation" not in uncond:
        print(f"{path}: /cicd or /cicd-helm-chart-creation is not an unconditional pin"); sys.exit(1)
    for sid, trigger in [("cicd-container-creation", r"containers/"),
                         ("cicd-dependency-management", r"renovate\.json|pin|dependency"),
                         ("cicd-renovate-changelog", r"renovate pr|release notes|changelog")]:
        if sid in uncond:
            print(f"{path}: /{sid} is pinned unconditionally — it must be path-conditional"); sys.exit(1)
        hits = lines_with(sec, sid)
        if not hits or not any(re.search(r"\bif\b|\bwhen\b", h, re.I) and re.search(trigger, h, re.I) and re.search(r"before editing|before", h, re.I) for h in hits):
            print(f"{path}: no conditional MUST-load of /{sid} keyed on {trigger!r} with a before-editing gate"); sys.exit(1)
sec = skills_section(".rulesync/subagents/agent-dep-mgr.md")
uncond = {m.group(1) for l in sec.splitlines() if (m := re.fullmatch(r"\s*/([a-z0-9][a-z0-9-]*)\s*", l))}
if "cicd-dependency-management" not in uncond:
    print("agent-dep-mgr lost its unconditional /cicd-dependency-management pin"); sys.exit(1)
if lines_with(sec, "cicd-container-creation") or lines_with(sec, "cicd-renovate-changelog"):
    print("agent-dep-mgr gained cicd conditionals — D03 leaves it alone"); sys.exit(1)
PY
  ok "t3[D03 AC3]: six bodies pin cicd + helm unconditionally and container/dependency/changelog only as path-conditional MUST-loads; agent-dep-mgr unchanged"
fi

# --- t4: helm deep-dives gated at their workflow steps -----------------------
if want t4; then
  python3 - "$HELM" <<'PY' || fail "t4[D03 AC2]: a helm references/ deep-dive has no read-before gate at its workflow step (inventory list only)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^## Workflow.*?(?=^## |\Z)", text)
if not m:
    print("no ## Workflow section"); sys.exit(1)
workflow = m.group(0)
gates = [("proxying.md", r"ingress|proxy"), ("chart-templates.md", r"scaffold|Chart\.yaml"),
         ("storage-and-secrets.md", r"ExternalSecret|secrets"), ("values-and-appset.md", r"ApplicationSet|appset"),
         ("mcp-servers.md", r"MCPServer|MCP server")]
for ref, trigger in gates:
    hits = [l for l in workflow.splitlines() if ref in l]
    if not any(re.search(r"read before|read .* before", h, re.I) and re.search(trigger, h, re.I) for h in hits):
        print(f"{ref}: no 'read before ... {trigger}' gate line in ## Workflow"); sys.exit(1)
    if ref not in text.split("## Workflow")[0]:
        print(f"{ref}: dropped from the inventory list — keep the inventory, add the gate"); sys.exit(1)
PY
  ok "t4[D03 AC2]: all five helm deep-dives carry read-before gates at their workflow steps (inventory kept)"
fi

# --- t5: read attestation defined in existing RESULT fields ------------------
if want t5; then
  grep -q 'commands_run' "$PARENT" \
    && grep -qE 'read (skills/cicd-helm-chart-creation/references/|skills/[^ ]*references/)[^ ]* => read' "$PARENT" \
    || fail "t5[D03 AC5]: cicd MAP does not define the attestation shape — commands_run naming the exact reference path read"
  grep -q 'commands_run' "$HELM" \
    || fail "t5[D03 AC5]: helm read-before steps do not name the commands_run attestation"
  ok "t5[D03 AC5]: read attestation lives in commands_run ('read <exact reference path> => read') in the cicd MAP and helm steps"
fi

# --- t6: auto-selectable, no force mechanism, prose kept ---------------------
if want t6; then
  python3 - "$PARENT" "$HELM" <<'PY' || fail "t6[D03 AC4]: a cicd frontmatter gained an autoinvoke/disable flag, or a force-load mechanism appeared"
import re, sys
for path in sys.argv[1:3] + ["skills/cicd-container-creation/SKILL.md", "skills/cicd-dependency-management/SKILL.md", "skills/cicd-renovate-changelog/SKILL.md"]:
    text = open(path, encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---", text, re.S)
    if m and re.search(r"autoinvoke|disable-model-invocation", m.group(1)):
        print(f"{path}: autoinvoke/disable-model-invocation added — Q27 keeps cicd* auto-selectable"); sys.exit(1)
    if re.search(r"@(?:cicd|skill)[\w-]*|force[-_ ]?load|load-also", text):
        print(f"{path}: force-load mechanism present"); sys.exit(1)
text = open(sys.argv[1], encoding="utf-8").read()
for h in ("## Repo organization", "## Validation", "## Pin locations", "## Third-party ci-cd"):
    if h not in text:
        print(f"cicd parent lost {h} — prose stays verbatim"); sys.exit(1)
PY
  ok "t6[D03 AC4]: every cicd* frontmatter stays auto-selectable, no force mechanism; organization/validation/pin/third-party prose kept"
fi

printf 'PASS: cicd-map checks (%d ok)\n' "$checks"