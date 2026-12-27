#!/usr/bin/env bash
# AD-379 dep-mgr outcome changes + dep-card labeling (2026/2026-12-ad-376-
# feat-mcp-board-coord-batch, C04; chunks/C04.md "## Tests" + AC2/AC3).
# Three review-dependency behavior changes (re-homed from agent-dep-mgr by AD-504 C03) (lead-with-recommendation PR comments,
# AD-352 no-commit compliance, session/worktree archive) + the owner ruling
# Q4 dep-card tracking values (`Coord: Dependency` dropdown + `Pipeline:
# Dependencies` label) at creation AND reconcile-time apply to pre-existing
# untracked dep cards.
#
# AC trace:
#   G1[AC2] the dep-mgr contract leads its PR comments with the merge
#          recommendation.
#   G2[AC2] merge-able + no work needed -> commit NO context files (AD-352
#          no-commit law cited by name), summarize to the CARD comment.
#   G3[AC2] no code work -> archive session + worktree.
#   G4[AC3] the dep-card wording names the creation stamp AND the reconcile-
#          time apply (Q4 widening), both tracking values, AD-352-consistent,
#          and the boards "no labels" Creation law carries its dep-card
#          carve-out; agent-card-reconcile's body cites the same.
#
# Outcome-level wording pins: the exact phrasing is dev's choice, so these
# anchor on the contract home (the agent body, or agents-role-dependency
# if the contract lives there) and grep the windows for the required
# substance — never for one spelling of the sentence.
#
# Designed-red at test-write: the behavior changes have not landed.
#
# Usage:
#   bash tests/agent-dep-mgr/ad-379-posture.sh        # G1..G4
#   bash tests/agent-dep-mgr/ad-379-posture.sh G3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

DEPMGR=".rulesync/subagents/agent-review.md"
ROLE_DEP=".rulesync/skills/agents-role-dependency/SKILL.md"
BOARDS=".rulesync/skills/boards-reconcile/SKILL.md"
BOARDS_GEN=".opencode/skills/boards-reconcile/SKILL.md"
RECON=".rulesync/subagents/agent-card-reconcile.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["g$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^g[1-4]$ ]] || fail "unknown check id '$a' (expected G1..G4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# dep-contract-text: the agent body + the role skill concatenated — the
# behavior contract's home is one or the other (chunk C04 task 2). The
# concatenation lands in a temp file the checkers read BY PATH: a heredoc
# program on `python3 -` owns stdin, so piping into `python3 - <<PY` would
# silently starve the checker (text always empty) — the harness defect the
# C04 dev round reported.
CONTRACT=""
TMP=$(mktemp -d /tmp/opencode/ad379-posture.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT
dep_contract() { CONTRACT="$TMP/dep-contract.txt"; cat "$DEPMGR" "$ROLE_DEP" 2>/dev/null >"$CONTRACT"; }

if want g1; then
  dep_contract
  python3 - "$CONTRACT" <<'PY' || fail "G1[AC2]: the dep-mgr contract does not lead its PR comments with the merge recommendation (designed red until C04 dev lands)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)(lead|first|top)[^.]{0,200}(merge )?recommendation|recommendation[^.]{0,120}(lead|first|top)", text):
    print("no lead-with-recommendation wording for PR comments"); sys.exit(1)
if not re.search(r"(?i)PR comment|comment on the PR|post[^.]{0,60}comment", text):
    print("the recommendation wording is not attached to the PR-comment surface"); sys.exit(1)
PY
  ok "G1[AC2]: PR comments lead with the merge recommendation"
fi

if want g2; then
  dep_contract
  python3 - "$CONTRACT" <<'PY' || fail "G2[AC2]: the no-commit + card-comment path is not stated (merge-able + no work needed -> commit NO context files, summarize to the CARD comment; AD-352 no-commit law cited by name)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)Dep-update no-commit law|no-commit law", text):
    print("the AD-352 no-commit law is not cited"); sys.exit(1)
if not re.search(r"(?i)(no|never|commit no)[^.]{0,120}(context|files)|commit NO context", text):
    print("the no-context-commit obligation is not stated"); sys.exit(1)
if not re.search(r"(?i)card comment|CARD comment|comment (instead|on the card)", text):
    print("the card-comment summarization alternative is not stated"); sys.exit(1)
PY
  ok "G2[AC2]: AD-352 no-commit path cited + the card-comment alternative stated"
fi

if want g3; then
  dep_contract
  python3 - "$CONTRACT" <<'PY' || fail "G3[AC2]: the no-code-work outcome is not stated as hand-back only (review-dependency archives nothing; the coord's safe-to-merge cleanup owns archiving)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"(?i)never (the )?pr|never (the )?branch", text):
    print("no never-PR/never-branch wording"); sys.exit(1)
if not re.search(r"(?i)safe-to-merge cleanup|coord.*cleanup|cleanup.*coord", text):
    print("no coord-owned safe-to-merge cleanup"); sys.exit(1)
if not re.search(r"(?i)archiv", text):
    print("no archive wording in the cleanup gate"); sys.exit(1)
PY
  ok "G3[AC2]: no code work -> hand-back only, never PR/branch; archiving is the coord's safe-to-merge cleanup"
fi

if want g4; then
  for f in "$BOARDS" "$BOARDS_GEN"; do
    python3 - "$f" <<'PY' || fail "G4[AC3]: $f lacks the Q4 dep-card wording — creation stamp AND reconcile-time apply of 'Coord: Dependency' + 'Pipeline: Dependencies' to pre-existing untracked dep cards (the reuse-before-create pass), AD-352-consistent, with the dep-card carve-out beside the no-labels Creation law"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
errs = []
if "Coord: Dependency" not in text:
    errs.append("no 'Coord: Dependency' tracking value")
if "Pipeline: Dependencies" not in text:
    errs.append("no 'Pipeline: Dependencies' label value")
if not re.search(r"(?i)pre-?existing|untracked", text):
    errs.append("no reconcile-time apply to pre-existing untracked dep cards (Q4 widening)")
if not re.search(r"(?i)creation", text):
    errs.append("no creation-stamp wording")
if not re.search(r"(?i)AD-352|no-commit", text):
    errs.append("the wording is not AD-352-consistent")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  # The carve-out sits beside the no-labels Creation law (SKILL.md:228 area),
  # and the reconciler body cites the same values.
  python3 - "$BOARDS" <<'PY' || fail "G4[AC3]: the boards sweep paragraph carries the no-labels law without the dep-card carve-out, or agent-card-reconcile does not cite the dep-card tracking values"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?i)no labels[^.]*\(?[Cc]reation law", text)
if not m:
    print("the no-labels Creation law sentence is gone (the carve-out has no anchor)"); sys.exit(1)
win = text[max(0, m.start() - 800):m.end() + 800]
if not re.search(r"(?i)Coord: Dependency|Pipeline: Dependencies", win):
    print("the dep-card carve-out does not sit beside the Creation law"); sys.exit(1)
recon = open(".rulesync/subagents/agent-card-reconcile.md", encoding="utf-8").read()
# The tracking values are single-authored in boards-reconcile (checked above);
# the reconciler body cites the Dependency mode it spawns for dep cards.
if not re.search(r"(?i)`Coord` dropdown[^.]{0,120}Dependency|Dependency[^.]{0,120}`Coord`", recon):
    print("agent-card-reconcile's body does not cite the Dependency Coord mode"); sys.exit(1)
PY
  ok "G4[AC3]: creation stamp + reconcile-time apply (Q4) in boards src+mirror, carve-out beside the Creation law, reconciler cites"
fi

printf 'PASS: ad-379-posture checks (%d ok)\n' "$checks"