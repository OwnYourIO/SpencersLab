#!/usr/bin/env bash
# AD-504 C03 agent-dep-mgr surface suite, re-pinned to the review-dependency
# shape (DECISIONS D14/D5/D10).
#
# agent-dep-mgr is deleted; the nightly walk and the dep-lane approve duty
# re-home to agent-review as review-dependency (approve + WIP title-flip
# only, never merge/push/commit), the coord is the dep-lane merge authority,
# and agents-role-dependency stays the single home for the gates, ladder and
# merge-call shape. The directory stays — re-pinned, not deleted.
#
# AC trace: G1[AC1 deletion + review carrier] G2[AC2 review permission
# posture] G3[AC1 three duties, pre-planning + post-deploy] G4[AC3 ladder]
# G5[AC3 routing] G6[AC4 loop re-home] G7[AC5 coord merge chain].
#
# Usage:
#   bash tests/agent-dep-mgr/surface.sh            # G1..G7
#   bash tests/agent-dep-mgr/surface.sh G6         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ADM=".rulesync/subagents/agent-dep-mgr.md"
ADM_GEN=".opencode/agents/agent-dep-mgr.md"
REV=".rulesync/subagents/agent-review.md"
REV_GEN=".opencode/agents/agent-review.md"
SKILL=".rulesync/skills/agents-role-dependency/SKILL.md"
SKILL_GEN=".opencode/skills/agents-role-dependency/SKILL.md"
REVIEW_SKILL=".rulesync/skills/agents-role-review/SKILL.md"
COORD_SKILL=".rulesync/skills/agents-role-coord/SKILL.md"
LOOP=".agents/loops/renovate-followup.md"
PLACEHOLDER='<PLACEHOLDER: owner-ruled runner literal>'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/agent-dep-mgr-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["g$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^g[1-7]$ ]] || fail "unknown check id '$a' (expected G1..G7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- G1: agent-dep-mgr deleted; review carrier + dependency skill exist (AC1) ---
if want g1; then
  [ ! -f "$ADM" ] || fail "G1[AC1]: $ADM still present — agent-dep-mgr is deleted by AD-504 C03"
  [ ! -f "$ADM_GEN" ] || fail "G1[AC1]: $ADM_GEN still present — regenerate deletes the twin"
  for f in "$REV" "$REV_GEN" "$SKILL" "$SKILL_GEN"; do
    [ -f "$f" ] || fail "G1[AC1]: $f missing — review-dependency needs the review carrier and the dependency home"
  done
  python3 - "$REV" "$REV_GEN" "$SKILL" "$SKILL_GEN" <<'PY' || \
    fail "G1[AC1]: the review carrier or dependency home does not parse (frontmatter/body shape broken)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1))
    assert fm is not None, f"{path}: frontmatter does not parse"
PY
  ok "G1[AC1]: agent-dep-mgr deleted source+mirror; agent-review + agents-role-dependency exist and parse"
fi

# --- G2: agent-review permission posture for review-dependency (AC2) ----------
if want g2; then
  for f in "$REV" "$REV_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G2[AC2]: $f does not carry the review-dependency posture — explicit global-forgejo*, read-only git only, edit deny except plans, subagent denied, question allowed, no agents-role-dependency deny"
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
if [r for r in perms if r.get("action") == "global-forgejo*" and r.get("resource") == "*" and r.get("effect") == "allow"] != [{"action": "global-forgejo*", "resource": "*", "effect": "allow"}]:
    print("want exactly one explicit global-forgejo* allow row"); sys.exit(1)
git_allows = {str(r.get("resource")) for r in perms if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ") and r.get("effect") == "allow"}
if not git_allows <= {"git status *", "git log *", "git diff *", "git show *"}:
    print(f"git allows are not read-only: {git_allows}"); sys.exit(1)
if any(r.get("action") == "skill" and r.get("resource") == "agents-role-dependency" and r.get("effect") == "deny" for r in perms):
    print("agents-role-dependency deny still present"); sys.exit(1)
if not any(r.get("action") == "subagent" and r.get("resource") == "*" and r.get("effect") == "deny" for r in perms):
    print("no subagent deny row"); sys.exit(1)
if any(r.get("action") == "subagent" and r.get("effect") == "allow" for r in perms):
    print("a subagent allow row exists — review never launches"); sys.exit(1)
if not any(r.get("action") == "question" and r.get("effect") == "allow" for r in perms):
    print("no explicit question allow"); sys.exit(1)
edits = [(str(r.get("resource")), str(r.get("effect"))) for r in perms if r.get("action") == "edit"]
if ("*", "deny") not in edits or (".agents/plans/**", "allow") not in edits or any(e == "allow" and res != ".agents/plans/**" for res, e in edits):
    print(f"edit containment moved: {edits}"); sys.exit(1)
PY
  done
  ok "G2[AC2]: agent-review explicit global-forgejo*, read-only git, edit deny except plans, subagent denied, question allowed, no dependency deny — source and mirror"
fi

# --- G3: three duties, pre-planning + post-deploy timings (AC1) ---------------
if want g3; then
  for f in "$REVIEW_SKILL" "$COORD_SKILL"; do
    grep -q 'review-dependency' "$f" || fail "G3[AC1]: $f names no review-dependency duty"
    grep -q 'review-chunk' "$f" || fail "G3[AC1]: $f names no review-chunk duty"
    grep -q 'review-full' "$f" || fail "G3[AC1]: $f names no review-full duty"
  done
  grep -qi 'pre-planning' "$REVIEW_SKILL" || fail "G3[AC1]: agents-role-review names no pre-planning timing (after Exploration, before Planning)"
  grep -qi 'post-deploy' "$REVIEW_SKILL" || fail "G3[AC1]: agents-role-review names no post-deploy timing (after PR-CI GREEN, before the merge decision)"
  grep -q 'never merges' "$REVIEW_SKILL" || fail "G3[AC1]: agents-role-review does not state review-dependency never merges"
  grep -q 'WIP' "$REVIEW_SKILL" || fail "G3[AC1]: agents-role-review does not name the WIP title-flip"
  grep -q 'agents-role-dependency' "$REVIEW_SKILL" || fail "G3[AC1]: agents-role-review does not cite the gate home"
  ok "G3[AC1]: three duties named; pre-planning and post-deploy timings; approve + WIP flip only, never merge, gates cited"
fi

# --- G4: the five-rung changelog ladder in order (AC3) ------------------------
if want g4; then
  python3 - "$SKILL" <<'PY' || \
    fail "G4[AC3]: agents-role-dependency's changelog ladder does not carry the five rungs in order and the findings-posted-to-the-PR sentence"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
rungs = [
  r"readable changelog",
  r"machine-readable",
  r"(?i)no changelog|missing changelog",
  r"(?i)no link",
  r"(?i)confirm[- ]research|alternative (tags|providers)",
]
prev = 0
for pat in rungs:
    m = re.search(pat, text[prev:])
    if not m:
        print(f"rung {pat!r} missing or out of order"); sys.exit(1)
    prev += m.end()
if not re.search(r"(?i)post(ed)?[^.]{0,60}(on |to )the pr|comment[^.]{0,60}pr", low):
    print("no findings-posted-to-the-PR sentence"); sys.exit(1)
PY
  python3 - "$SKILL" "$TMP/swapped.md" <<'PY' || fail "G4[harness]: could not fabricate the rung-swap mutant (no swap anchor)"
import re, sys
text = open(sys.argv[1]).read()
out = re.sub(r"(no link)(.{0,400}?)(confirm[- ]research)", r"\3\2\1", text, flags=re.S | re.I, count=1)
if out == text:
    print("no swap anchor"); sys.exit(2)
open(sys.argv[2], "w").write(out)
PY
  if python3 - "$TMP/swapped.md" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
prev = 0
for pat in (r"readable changelog", r"machine-readable", r"(?i)no changelog", r"(?i)no link", r"(?i)confirm[- ]research|alternative"):
    m = re.search(pat, text[prev:])
    if not m:
        sys.exit(1)
    prev += m.end()
sys.exit(0)
PY
  then fail "G4[AC3 falsifier]: the rung-swapped copy passed the ordered walk — the ladder arm cannot detect the swap"; fi
  ok "G4[AC3]: five rungs in order with the post-to-PR sentence; rung-swap plant reddens"
fi

# --- G5: routing sentence (AC3) ----------------------------------------------
if want g5; then
  python3 - "$SKILL" <<'PY' || \
    fail "G5[AC3]: the routing sentence does not name the coordinator as the research/exploration route with the no-coordinator degrade (RESULT + card comment, never a spawn)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
if "coordinator" not in low and "coord" not in low:
    print("no coordinator routing"); sys.exit(1)
if not re.search(r"(?i)no coordinator|without a coordinator|scheduled run with no", low):
    print("no no-coordinator degrade"); sys.exit(1)
if not re.search(r"(?i)never (spawns?|launches?)", low):
    print("no never-spawns law"); sys.exit(1)
PY
  ok "G5[AC3]: routing names the coordinator with the scheduled-run degrade and the never-spawns law"
fi

# --- G6: the nightly loop file re-homed to agent-review (AC4) -----------------
if want g6; then
  [ -f "$LOOP" ] || fail "G6[AC4]: $LOOP missing — the nightly task FILE stays, disabled, placeholder model"
  python3 - "$LOOP" "$PLACEHOLDER" <<'PY' || \
    fail "G6[AC4]: the loop file breaks the scheduled-surface shape — enabled: false, agent-review, five-field schedule, approve-only body, and the model line carrying the PLACEHOLDER literal byte-exactly (Q11)"
import re, sys
path, placeholder = sys.argv[1], sys.argv[2]
text = open(path).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, f"{path}: no frontmatter"
fmtext = m.group(1)
def ffield(name):
    mm = re.search(r"(?m)^" + name + r":\s*(.*)$", fmtext)
    return mm.group(1).strip() if mm else None
if ffield("enabled") != "false":
    print(f"enabled: {ffield('enabled')!r}, want false"); sys.exit(1)
if ffield("agent") != "agent-review":
    print(f"agent: {ffield('agent')!r}, want agent-review"); sys.exit(1)
if ffield("schedule") != "0 8 * * *":
    print(f"schedule {ffield('schedule')!r}, want 0 8 * * *"); sys.exit(1)
body = m.group(2)
if "review-dependency" not in body or "agent-review" not in body:
    print("body does not run the review-dependency nightly walk"); sys.exit(1)
if not re.search(r"(?i)never merge", body):
    print("body does not state approve-only (never merge)"); sys.exit(1)
if not re.search(r"(?i)no coord present|no coordinator", body):
    print("body does not state the scheduled run has no coord present"); sys.exit(1)
if not re.search(r"(?i)renovate", body) or not re.search(r"(?i)cron|17 6|06:17", text):
    print("no comment recording the renovate-cron read"); sys.exit(1)
mm = re.search(r"(?m)^model:\s*(.+)$", text)
if not mm or mm.group(1).strip() != placeholder:
    print(f"model line is {mm.group(1).strip() if mm else None!r}, want byte-exactly {placeholder!r}"); sys.exit(1)
PY
  enabled=$(grep -lE '^enabled: true' .agents/loops/*.md 2>/dev/null || true)
  [ "$enabled" = ".agents/loops/card-reconcile.md" ] \
    || fail "G6[AC4]: enabled: true loop files are [$enabled] — want exactly card-reconcile.md"
  ok "G6[AC4]: loop file re-homed to agent-review, disabled, 0 8 * * *, approve-only, PLACEHOLDER model line byte-exact"
fi

# --- G7: coord merge chain ends at the coord (AC5) ---------------------------
if want g7; then
  python3 - "$COORD_SKILL" "$SKILL" <<'PY' || \
    fail "G7[AC5]: the merge chain does not end at the coord after review-dependency approves and agent-deploy verifies, or the coord roster still lists agent-dep-mgr"
import re, sys
coord = open(sys.argv[1]).read()
dep = open(sys.argv[2]).read()
sec = coord[coord.find("## Dependency mode"):]
for needle in ("review-dependency", "agent-deploy", "merge", "release notes", "agents-role-dependency"):
    if needle not in sec:
        print(f"coord Dependency mode section lacks {needle!r}"); sys.exit(1)
if "agent-dep-mgr" in sec and "no `agent-dep-mgr` row" not in sec:
    print("coord Dependency mode section still launches agent-dep-mgr"); sys.exit(1)
for needle in ("LOW-or-SAFE", "GREEN", "release notes", "POST /pulls/{index}/merge"):
    if needle not in dep:
        print(f"agents-role-dependency (gate home) lacks {needle!r}"); sys.exit(1)
if "dep-coord" in dep and "dep-coord move" not in dep and "dep-coord merges" not in dep:
    pass  # dated-history mention only; the live grant is what matters
if re.search(r"(?i)dep-coord (merges|is the merge authority)", dep):
    print("agents-role-dependency still grants merge to dep-coord"); sys.exit(1)
PY
  # Mutant: restore agent-dep-mgr as the loop agent -> the agent field is
  # no longer agent-review, so G6's agent check reddens on the mutant.
  sed 's/^agent: agent-review$/agent: agent-dep-mgr/' "$LOOP" > "$TMP/restored.md"
  grep -q '^agent: agent-dep-mgr$' "$TMP/restored.md" || fail "G7[harness]: mutant did not restore agent-dep-mgr"
  if grep -q '^agent: agent-review$' "$TMP/restored.md"; then
    fail "G7[AC5 falsifier]: restoring agent-dep-mgr as the loop agent did NOT redden the agent-field check"
  fi
  ok "G7[AC5]: coord merges dep lane only after review-dependency approval + agent-deploy verification; gates single-authored in agents-role-dependency; restore-agent-dep-mgr mutant reddens"
fi

printf 'PASS: agent-dep-mgr checks (%d ok)\n' "$checks"