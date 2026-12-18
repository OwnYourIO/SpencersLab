#!/usr/bin/env bash
# AD-294 C01 — skills/renovate-changelog surface lane (2026-12-chore-renovate-skills, agent-test).
#
# Pins C01's acceptance criteria over the new self-written skill and the one
# cross-reference line it owes skills/dependency-management/SKILL.md:
# frontmatter + trigger-only description (AC1), ladder rungs in order with the
# repo's actual tool names and no gh/github-mcp residue (AC2, D13), the
# never-invent contract with failed-rungs output and the trap citation (AC3,
# AC4), and every named repo path resolving (AC5). AC6 (aislop) rides CI, not
# this suite.
#
# Red posture: ALL FOUR checks are DESIGNED RED pre-creation — the skill file
# does not exist at base. t2's dependency-management leg is diff-scoped (only
# ADDED lines must carry resolving paths), so the file's pre-existing backtick
# spans (upstream filenames, placeholder templates) never redden the suite.
#
# AC trace: t1[AC1] t2[AC5] t3[AC2] t4[AC3+AC4].
#
# Usage:
#   bash tests/ad-294/renovate-changelog-skill.sh           # t1..t4
#   bash tests/ad-294/renovate-changelog-skill.sh t1 t4     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL="skills/renovate-changelog/SKILL.md"
DEPMGT="skills/dependency-management/SKILL.md"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SKILL" ] || fail "t-ctx: $SKILL is missing — the skill has not been authored (designed red until C01)"
[ -f "$DEPMGT" ] || fail "t-ctx: $DEPMGT is missing"

BASE=$(git merge-base main HEAD)

# --- t1: frontmatter carries name + trigger-only description (C01 AC1) -------
if want t1; then
  python3 - "$SKILL" <<'PY' || fail "t1[AC1]: frontmatter/description contract unmet — designed red until C01"
import re, sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
if not m:
    print(f"{path}: no YAML frontmatter", file=sys.stderr); sys.exit(1)
fm = m.group(1)

name = re.search(r"^name:\s*(\S+)", fm, re.M)
desc = re.search(r"^description:\s*(.+?)(?=\n[A-Za-z_-]+:|\Z)", fm, re.M | re.S)
if not name:
    print(f"{path}: frontmatter lacks name:", file=sys.stderr); sys.exit(1)
if not desc:
    print(f"{path}: frontmatter lacks description:", file=sys.stderr); sys.exit(1)
if name.group(1) != "renovate-changelog":
    print(f"{path}: name is {name.group(1)!r}, expected renovate-changelog (skill id = directory name)", file=sys.stderr); sys.exit(1)

# SDO law (writing-skills): the description states triggering conditions only.
# Workflow-summary phrasing is the banned shape — an agent that reads a process
# summary in the description follows it instead of the skill body.
d = desc.group(1).strip().strip('"').strip("'")
banned = [
    r"then dispatch",
    r"the skill will",
    r"this skill will",
    r"the skill (walks|runs|dispatches|starts)",
]
for pat in banned:
    if re.search(pat, d, re.I):
        print(f"{path}: description carries workflow-summary phrasing {pat!r} — it states triggering conditions only (SDO law)", file=sys.stderr); sys.exit(1)
print("t1-frontmatter-ok")
PY
  ok "t1[AC1]: frontmatter carries name + a trigger-only description (no workflow-summary phrasing)"
fi

# --- t2: every named repo path resolves (C01 AC5) -----------------------------
# Detector: backtick spans starting at a known repo-root prefix. Spans outside
# the prefix list (URLs, upstream filenames, placeholder templates) are not
# repo paths and are skipped — the pre-existing dependency-management file
# carries many of those, and C01 owes it ONE line only.
if want t2; then
  BASE="$BASE" python3 - "$SKILL" "$DEPMGT" <<'PY' || fail "t2[AC5]: a named repo path does not resolve — designed red until C01"
import os, re, subprocess, sys

skill, depmgmt = sys.argv[1], sys.argv[2]
PREFIXES = ("charts/", "services/", "containers/", "skills/", "tests/", "scripts/",
            ".rulesync/", ".agents/", ".opencode/", ".forgejo/", "custom-values/",
            "renovate.json", "AGENTS.md")

def repo_paths(spans):
    out = set()
    for s in spans:
        s = re.sub(r":\d+(-\d+)?$", "", s.strip())  # :123 / :123-456 line suffixes
        if any(s.startswith(p) for p in PREFIXES) and " " not in s and "<" not in s:
            out.add(s)
    return out

spans = lambda text: re.findall(r"`([^`\n]+)`", text)

# New file: every span. dependency-management: spans on ADDED lines only —
# the file's pre-existing backticks are not this chunk's debt.
diff = subprocess.run(
    ["git", "diff", os.environ["BASE"] + "..HEAD", "--", depmgmt],
    capture_output=True, text=True, check=True).stdout
added = "\n".join(l[1:] for l in diff.splitlines() if l.startswith("+") and not l.startswith("+++"))
# Working tree counts too (the run may not have committed yet).
wt = subprocess.run(["git", "diff", "--", depmgmt], capture_output=True, text=True, check=True).stdout
added += "\n" + "\n".join(l[1:] for l in wt.splitlines() if l.startswith("+") and not l.startswith("+++"))

missing = [p for p in sorted(repo_paths(spans(open(skill, encoding="utf-8").read())) | repo_paths(spans(added)))
           if not os.path.exists(p)]
if missing:
    print("unresolved repo paths: " + "; ".join(missing), file=sys.stderr); sys.exit(1)
print("t2-paths-ok")
PY
  ok "t2[AC5]: every backtick-quoted repo path in the new skill (and dependency-management's added lines) resolves"
fi

# --- t3: ladder rungs in order, real tool names, no gh/github-mcp (C01 AC2) ---
if want t3; then
  python3 - "$SKILL" <<'PY' || fail "t3[AC2]: the ladder is out of order, under-named, or carries gh/github-mcp residue — designed red until C01"
import re, sys

text = open(sys.argv[1], encoding="utf-8").read()

# Rung order: first occurrences strictly increasing, per the plan's ladder.
RUNGS = [
    r"PR body",
    r"source repo",              # also matches "source repository"
    r"release-notes-mcp",
    r"packagetrack",
    r"renovatebot\.com/diffs",
    r"web[- ]?search|searxng",
]
pos = -1
for i, pat in enumerate(RUNGS, 1):
    m = re.search(pat, text, re.I)
    if not m:
        print(f"ladder rung {i} ({pat!r}) is absent from the skill", file=sys.stderr); sys.exit(1)
    if m.start() <= pos:
        print(f"ladder rung {i} ({pat!r}) does not appear after rung {i - 1}", file=sys.stderr); sys.exit(1)
    pos = m.start()

# The forge read tier is the truncated-body rung's tool (AC2 names it).
if not re.search(r"readonly-forgejo", text, re.I):
    print("the skill never names readonly-forgejo — AC2 requires the repo's actual tool names", file=sys.stderr); sys.exit(1)

# D13: no gh CLI, no github-mcp tool reference anywhere in the ladder.
for pat, why in [
    (r"\bgh\s+(api|pr|issue|release|repo|label|search|browse|diff)\b", "gh CLI invocation"),
    (r"github-mcp", "github-mcp reference"),
]:
    m = re.search(pat, text, re.I)
    if m:
        print(f"D13 violation — {why} at offset {m.start()}: {text[max(0, m.start()-40):m.end()+40]!r}", file=sys.stderr); sys.exit(1)
print("t3-ladder-ok")
PY
  ok "t3[AC2]: rungs appear in order with the repo's tool names; no gh CLI or github-mcp reference (D13)"
fi

# --- t4: never-invent contract + traps cited by section + the cross-ref line ---
if want t4; then
  python3 - "$SKILL" "$DEPMGT" <<'PY' || fail "t4[AC3+AC4]: the output contract or the dependency-management linkage is incomplete — designed red until C01"
import re, sys

skill, depmgmt = sys.argv[1], sys.argv[2]
text = open(skill, encoding="utf-8").read()

if not re.search(r"never invent", text, re.I):
    print("the never-invent-notes contract is not stated", file=sys.stderr); sys.exit(1)
if not re.search(r"failed rungs?", text, re.I):
    print('the failed-rungs output of the "no notes found" contract is not stated', file=sys.stderr); sys.exit(1)
# AC4: traps cited BY SECTION NAME, not restated.
if "Renovate changelog mechanics" not in text:
    print("the traps are not cited by dependency-management's section name", file=sys.stderr); sys.exit(1)

dm = open(depmgmt, encoding="utf-8").read()
m = re.search(r"^## Tooling \(MCP surfaces\)\n(.*?)(?=^## )", dm, re.M | re.S)
if not m:
    print(f"{depmgmt}: Tooling section not found", file=sys.stderr); sys.exit(1)
if "renovate-changelog" not in m.group(1):
    print("dependency-management's Tooling section carries no cross-reference to renovate-changelog — discovery must work from both directions (AC4)", file=sys.stderr); sys.exit(1)
print("t4-contract-ok")
PY
  # Scope tripwire: C01 edits dependency-management with ONE cross-reference
  # line only — every added line must mention the new skill.
  { git diff "$BASE"..HEAD -- "$DEPMGT"; git diff -- "$DEPMGT"; } \
    | grep '^+' | grep -v '^+++' | grep -qv 'renovate-changelog' \
    && fail "t4[AC4]: dependency-management gained a line that does not mention renovate-changelog — C01 owes it one cross-reference line only"
  ok "t4[AC3+AC4]: never-invent + failed-rungs stated; traps cited by section name; the cross-reference line exists in Tooling and nothing else moved"
fi

printf 'ad-294 C01 renovate-changelog surface: %d checks passed\n' "$checks"