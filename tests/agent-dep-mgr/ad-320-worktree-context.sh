#!/usr/bin/env bash
# AD-320 C01 contract suite (2026/2026-12-chore-ad-320-chore-dep-mgr-worktree-
# context, chunks/C01.md "## Tests", AC1-AC5). The contract: the dep-mgr
# contract ("Worktree context" section) and agent body grow the two owner-
# directive duties — verify-before-any-git-write (session cwd is a worktree
# under .agents/worktrees/; scheduled-path degrade to read-only duties with
# commit asks riding RESULT + card comment, never a git write from the main
# checkout) and hand-off grounding (RESULT/questions/fresh-start resolve the
# location from the session's OWN working directory, never a plans-tree
# scan). The permission block gains ZERO rows (the card reserves permission
# changes for the owner); sources + generated mirrors stay rulesync-current.
#
# Outcome-level wording pins: the detection command inside the duty prose is
# dev's choice (C01 "Notes for dev"), so these grep the duty wording, not any
# `git rev-parse` spelling.
#
# AC trace: G1[AC1 verify duty + degrade, contract source AND mirror]
# G2[AC2 grounding sentence, contract source AND mirror]
# G3[AC4 permission-block diff-shape] G4[AC5 rulesync currency]
# G5[AC3 body duties + N2 elements survive in the Compaction paragraph].
#
# Designed-RED at test-write: the contract/body carry no worktree-context
# duties yet (G1/G2/G5's duty legs redden until dev lands C01). G3 is a
# green-today regression guard (permissions equal base today; a future added
# row reddens it) and G4 pins rulesync currency at all times. G5's N2 leg is
# green-today (the Compaction section already carries the trigger, the
# fresh-start law and the comply-cite close — the body edit must keep them).
#
# Usage:
#   bash tests/agent-dep-mgr/ad-320-worktree-context.sh        # G1..G5
#   bash tests/agent-dep-mgr/ad-320-worktree-context.sh G3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL=".rulesync/skills/agents-role-dependency/SKILL.md"
SKILL_GEN=".opencode/skills/agents-role-dependency/SKILL.md"
ADM=".rulesync/subagents/agent-dep-mgr.md"
ADM_GEN=".opencode/agents/agent-dep-mgr.md"
BASE="$(git merge-base main HEAD)"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["g$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^g[1-5]$ ]] || fail "unknown check id '$a' (expected G1..G5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- G1: verify-before-git-write duty + sanctioned no-coordinator degrade (AC1) ---
# Present in the contract source AND its generated mirror; wording is
# outcome-level (C01 Notes: dev picks the exact detection spelling).
if want g1; then
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G1[AC1]: $f lacks the verify-before-git-write duty or the sanctioned no-coordinator degrade (read-only duties proceed; commit-dependent work rides RESULT + card comment; never a git write from the main checkout)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)(verify|positively confirm|confirm)[^.]{0,200}worktree", text):
    print("no verify-before-git-write duty wording", file=sys.stderr)
    sys.exit(1)
if ".agents/worktrees/" not in text:
    print("duty does not name the worktree path .agents/worktrees/", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)(scheduled|no[- ]coordinator|without a coordinator)", text):
    print("degrade does not name the scheduled/no-coordinator path", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)read-only", text) or not re.search(r"(?i)RESULT[^.]{0,200}card comment|card comment[^.]{0,200}RESULT", text):
    print("degrade does not carry read-only duties + asks riding RESULT and the card comment", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)(never|must not|no)[^.]{0,120}main checkout", text):
    print("degrade does not forbid the git write from the main checkout", file=sys.stderr)
    sys.exit(1)
PY
  done
  ok "G1[AC1]: verify duty + no-coordinator degrade present in contract source AND mirror"
fi

# --- G2: hand-off/questions grounding follows the work (AC2) --------------------------
if want g2; then
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G2[AC2]: $f lacks the grounding duty (RESULT/questions/fresh-start resolve the location from the session's OWN working directory; a plans-tree scan is excluded)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)(RESULT|hand[- ]?off|questions)[^.]{0,200}(session|working directory|location)", text):
    print("no grounding sentence tying the hand-off/questions to the session location", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)(own[^.]{0,30})?(working directory|location|cwd)", text):
    print("grounding does not resolve from the session's own working directory", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)(never|not|no)[^.]{0,60}plans[- ]tree", text):
    print("grounding does not exclude the plans-tree scan", file=sys.stderr)
    sys.exit(1)
PY
  done
  ok "G2[AC2]: grounding sentence present in contract source AND mirror (plans-tree scan excluded)"
fi

# --- G3: permission block byte-identical to base except comments (AC4) ----------------
if want g3; then
  python3 - "$ADM" "$BASE" <<'PY' || \
    fail "G3[AC4]: agent-dep-mgr's permission block changed beyond comments — C01 adds ZERO rows; the card reserves permission changes for the owner (the optional self-mint grant is an owner leg, not this chunk)"
import re, subprocess, sys, yaml
def perms(text):
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
cur = perms(open(sys.argv[1]).read())
base_text = subprocess.run(['git', 'show', f'{sys.argv[2]}:{sys.argv[1]}'],
                           capture_output=True, text=True, check=True).stdout
base = perms(base_text)
# AD-478 C04 era-exemption: the role-skill firewall rows are renamed
# (pipeline-role-* -> agents-role-*, plus the new agents-role-explore row)
# — filter those rows from both sides so the freeze grades every other row.
def _fw(rs):
    return [r for r in rs if not (r.get('action') == 'skill' and ('pipeline-role-' in str(r.get('resource', '')) or 'agents-role-' in str(r.get('resource', ''))))]
cur, base = _fw(cur), _fw(base)
if cur != base:
    added = [r for r in cur if r not in base]
    removed = [r for r in base if r not in cur]
    if added:
        print(f'permission rows added: {added}', file=sys.stderr)
    if removed:
        print(f'permission rows removed: {removed}', file=sys.stderr)
    sys.exit(1)
PY
  ok "G3[AC4]: permission block equal to branch-base modulo comments — zero new rows"
fi

# --- G4: rulesync currency (AC5) -------------------------------------------------------
if want g4; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "G4[AC5]: rulesync generate --check dirty — C01 commits sources + generated output together"
  ok "G4[AC5]: rulesync generate --check clean"
fi

# --- G5: agent body carries both duties + the N2 elements survive (AC3) ---------------
if want g5; then
  for f in "$ADM" "$ADM_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G5[AC3]: $f body lacks a worktree duty sentence or a grounding sentence, or its Compaction & fresh-start paragraph lost an N2 element (trigger, fresh-start law, comply-cite close)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)(verify|positively confirm|confirm)[^.]{0,200}worktree", text):
    print("body lacks the verify-before-git-write duty", file=sys.stderr)
    sys.exit(1)
if not re.search(r"(?i)(RESULT|hand[- ]?off)[^.]{0,200}(session|working directory|location)", text):
    print("body lacks the hand-off grounding sentence", file=sys.stderr)
    sys.exit(1)
i = text.find("## Compaction & fresh-start")
if i < 0:
    print("no Compaction & fresh-start section", file=sys.stderr)
    sys.exit(1)
sec = text[i:]
pts = []
for n in ("hook", "pointer", "read order", "MUST-load", "derive"):
    # Needle lowered to match the lowered haystack — same case-insensitive
    # semantics as the authoritative N2 arm (agent-narratives win.py --ci).
    j = sec.lower().find(n.lower())
    if j < 0:
        print(f"Compaction paragraph lost the N2 element {n!r}", file=sys.stderr)
        sys.exit(1)
    pts.append(j)
if max(pts) - min(pts) > 1600:
    print(f"N2 elements span {max(pts) - min(pts)} > 1600 — scattered", file=sys.stderr)
    sys.exit(1)
PY
  done
  ok "G5[AC3]: both duty sentences in agent body + N2 elements survive in the Compaction paragraph"
fi

printf 'PASS: ad-320-worktree-context checks (%d ok)\n' "$checks"