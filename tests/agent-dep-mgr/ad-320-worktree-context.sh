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
ADM=".rulesync/subagents/agent-review.md"
ADM_GEN=".opencode/agents/agent-review.md"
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

# --- G1: read-only posture + sanctioned no-coordinator degrade (AC1) ----------
if want g1; then
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G1[AC1]: $f lacks the read-only posture (no git writes) or the sanctioned no-coordinator degrade (read-only duties proceed; commit-dependent work rides RESULT + card comment)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)no git writes|read-only", text):
    print("no read-only / no-git-writes posture"); sys.exit(1)
if not re.search(r"(?i)(scheduled|no[- ]coordinator|without a coordinator)", text):
    print("degrade does not name the scheduled/no-coordinator path"); sys.exit(1)
if not re.search(r"(?i)read-only", text) or not re.search(r"(?i)RESULT[^.]{0,200}card comment|card comment[^.]{0,200}RESULT", text):
    print("degrade does not carry read-only duties + asks riding RESULT and the card comment"); sys.exit(1)
if not re.search(r"(?i)(never|must not|no)[^.]{0,120}main checkout", text):
    print("degrade does not forbid the git write from the main checkout"); sys.exit(1)
PY
  done
  ok "G1[AC1]: read-only posture + no-coordinator degrade present in contract source AND mirror"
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

# --- G3: agent-review permission block carries no git write rows (AC4) --------
if want g3; then
  for f in "$ADM" "$ADM_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G3[AC4]: $f carries a git write row — review-dependency is read-only on git"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
git_allows = {str(r.get("resource")) for r in perms if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ") and r.get("effect") == "allow"}
if not git_allows <= {"git status *", "git log *", "git diff *", "git show *"}:
    print(f"git allows are not read-only: {git_allows}"); sys.exit(1)
PY
  done
  ok "G3[AC4]: agent-review permission block carries no git write rows — read-only git only"
fi

# --- G4: rulesync currency (AC5) -------------------------------------------------------
if want g4; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "G4[AC5]: rulesync generate --check dirty — C01 commits sources + generated output together"
  ok "G4[AC5]: rulesync generate --check clean"
fi

# --- G5: agent body carries the read-only posture + N2 elements (AC3) ---------
if want g5; then
  for f in "$ADM" "$ADM_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G5[AC3]: $f body lacks the read-only posture or the grounding sentence, or its Compaction paragraph lost an N2 element"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)never merge, push or commit|never merge, pushes", text):
    print("body lacks the read-only (never merge/push/commit) posture"); sys.exit(1)
if "read order" not in text.lower() or "fresh start" not in text.lower():
    print("body lacks the fresh-start / read-order grounding"); sys.exit(1)
i = text.find("## Compaction & fresh-start")
if i < 0:
    print("no Compaction & fresh-start section"); sys.exit(1)
sec = text[i:]
pts = []
for n in ("hook", "pointer", "read order", "MUST-load", "derive"):
    j = sec.lower().find(n.lower())
    if j < 0:
        print(f"Compaction paragraph lost the N2 element {n!r}"); sys.exit(1)
    pts.append(j)
if max(pts) - min(pts) > 1600:
    print(f"N2 elements span {max(pts) - min(pts)} > 1600 — scattered"); sys.exit(1)
PY
  done
  ok "G5[AC3]: read-only posture + grounding in agent body + N2 elements survive in the Compaction paragraph"
fi

printf 'PASS: ad-320-worktree-context checks (%d ok)\n' "$checks"