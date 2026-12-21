#!/usr/bin/env bash
# AD-379 census arms — agent-dep-coord, the fifth coord variant (2026/2026-12-
# ad-376-feat-mcp-board-coord-batch, C04; chunks/C04.md "## Tests" + AC1).
# The single new coordinator (owner ruling Q5: one name, no pair; commit-only,
# push legs ride its agent-deploy launch) keeps the board surface (Q5: dep
# cards are BOARD cards) and spawns agent-dep-mgr + agent-deploy ONLY.
#
# AC trace:
#   P1[AC1] the source + generated mirror exist (the roster arms in
#          agent-perms/surface.sh A24 and cf197 COORDS pin the name sets).
#   P2[AC1] permission shape: question allowed (repo hard rule); subagent
#          allows EXACTLY {agent-dep-mgr, agent-deploy} — no dev/code row
#          (dep work is dep-mgr's), with the matching roster bullets.
#          AD-416 C03 delta (owner directive 2026-12-21, plan Q3 = (a)): the
#          expectation leads the rows — the set widens to the five-row shape
#          {agent-dep-mgr, agent-deploy, agent-dev, agent-plan, agent-review}
#          and the three new roster bullets are pinned; P2 is INTERMEDIATE-RED
#          until C03 dev lands the rows in the same sanctioned edit shape
#          (the arm's own AC makes the frontmatter the authority).
#   P3[AC1] board surface kept: dev-boards* + pipeline_claim/release/status.
#   P4[AC1] COMMIT-ONLY: no `git push*` allow row (the coord-local tail's
#          blanket push deny shape — push legs ride the agent-deploy launch).
#   P5[AC1] the canonical never-advance-main floor deny rows are present
#          (A25/t36 auto-derive the carrier and grade byte-identity; this arm
#          pins the load-bearing spellings exist at all).
#
# Red posture: designed-red until C04 dev lands the source; P5's spellings are
# green the moment the file lands (the floor is a copy, never a retype).
#
# Usage:
#   bash tests/agent-perms/ad-379-dep-coord.sh        # P1..P5
#   bash tests/agent-perms/ad-379-dep-coord.sh P3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/subagents/agent-dep-coord.md"
GEN=".opencode/agents/agent-dep-coord.md"
BASELINE=".rulesync/subagents/agent-coord-local.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^p[1-5]$ ]] || fail "unknown check id '$a' (expected P1..P5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

if want p1; then
  [ -f "$SRC" ] || fail "P1[AC1]: $SRC missing — C04 dev has not landed the coord source (designed red)"
  [ -f "$GEN" ] || fail "P1[AC1]: $GEN missing — regenerate carries the mirror (designed red)"
  ok "P1[AC1]: the source + generated mirror exist"
fi

for arm in p2 p3 p4 p5; do
  want "$arm" || continue
  [ -f "$SRC" ] || fail "$arm[AC1]: $SRC missing (P1 owns the miss; every shape arm needs the file)"
done

if want p2; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "P2[AC1]: the subagent roster is not exactly {agent-dep-mgr, agent-deploy, agent-dev, agent-plan, agent-review} with question allowed — AD-416 C03 widens the roster per the owner directive 2026-12-21 (plan Q3 = (a)); intermediate red until dev lands the rows"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    subs = sorted(p["resource"] for p in perms
                  if p.get("action") == "subagent" and p.get("effect") == "allow")
    if subs != ["agent-dep-mgr", "agent-deploy", "agent-dev", "agent-plan", "agent-review"]:
        print(f"{path}: subagent allows {subs}, want exactly [agent-dep-mgr, agent-deploy, agent-dev, agent-plan, agent-review]"); sys.exit(1)
    if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
        print(f"{path}: no explicit question allow (repo hard rule)"); sys.exit(1)
PY
  # The roster bullets pair with the frontmatter rows in one commit (Scout C §3).
  for f in "$SRC" "$GEN"; do
    grep -qE '^- `agent-dep-mgr`' "$f" || fail "P2[AC1]: $f lacks the agent-dep-mgr roster bullet"
    grep -qE '^- `agent-deploy`' "$f" || fail "P2[AC1]: $f lacks the agent-deploy roster bullet"
    grep -qE '^- `agent-dev`' "$f" || fail "P2[AC1]: $f lacks the agent-dev roster bullet (AD-416 C03)"
    grep -qE '^- `agent-plan`' "$f" || fail "P2[AC1]: $f lacks the agent-plan roster bullet (AD-416 C03)"
    grep -qE '^- `agent-review`' "$f" || fail "P2[AC1]: $f lacks the agent-review roster bullet (AD-416 C03)"
  done
  ok "P2[AC1]: subagent allows exactly the five-row roster, question allowed, roster bullets paired"
fi

if want p3; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "P3[AC1]: the board surface is not kept — dev-boards* + pipeline_claim/release/status rows (Q5: dep cards are BOARD cards; the board-coord shape's registration trio)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    acts = [(str(p.get("action", "")), str(p.get("resource", "*")), str(p.get("effect", ""))) for p in perms]
    if not any(a.startswith("dev-boards") and e == "allow" for a, _, e in acts):
        print(f"{path}: no dev-boards* allow — the board surface is the dep coord's surface (Q5)"); sys.exit(1)
    for verb in ("pipeline_claim", "pipeline_release", "pipeline_status"):
        if not any(a == verb and e == "allow" for a, _, e in acts):
            print(f"{path}: missing the {verb} allow row"); sys.exit(1)
PY
  ok "P3[AC1]: dev-boards* + the registration trio kept (board surface per Q5)"
fi

if want p4; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "P4[AC1]: a git push allow row exists — agent-dep-coord is COMMIT-ONLY (Q5: the push legs ride its agent-deploy launch; the coord-local tail's blanket push-deny shape is the shape)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    for p in perms:
        if p.get("action") == "shell" and str(p.get("resource", "")).startswith("git push") \
                and p.get("effect") == "allow":
            print(f"{path}: push-allow row {p} — commit-only violated"); sys.exit(1)
PY
  ok "P4[AC1]: no push allow row — commit-only, push rides the agent-deploy launch"
fi

if want p5; then
  python3 - "$SRC" <<'PY' || fail "P5[AC1]: the canonical floor's load-bearing deny spellings are missing (A25/t36 grade the full byte-identity; this arm pins the spellings exist)"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
denies = {(str(p.get("resource", "")), str(p.get("effect", "")))
          for p in perms if p.get("action") == "shell"}
for want_r in ("git checkout main*", "git update-ref*", "git symbolic-ref*",
               "git push*main*", "git push*HEAD:main*"):
    if (want_r, "deny") not in denies:
        print(f"floor spelling missing: {want_r} deny"); sys.exit(1)
PY
  ok "P5[AC1]: the canonical floor's load-bearing deny spellings present (A25 grades byte-identity)"
fi

printf 'PASS: ad-379-dep-coord checks (%d ok)\n' "$checks"