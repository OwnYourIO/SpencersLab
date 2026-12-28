#!/usr/bin/env bash
# AD-379 dep-coord census arms, re-pinned by AD-504 C03.
#
# agent-dep-coord is deleted (AD-504 C01); Dependency mode now rides the
# single agent-coord. The dep-lane roster is the plan/dev/review loop plus
# agent-deploy verification, with review-dependency on agent-review and the
# coord as merge authority — no agent-dep-mgr, no separate dep-coord.
#
# AC trace:
#   P1[AC1] agent-dep-coord gone; agent-coord present source + mirror.
#   P2[AC1] agent-coord subagent allows are the eight-row roster (no
#          dep-mgr), question allowed.
#   P3[AC1] board surface kept: dev-boards* + pipeline_claim/release/status.
#   P4[AC1] Dependency mode is coord commit-only prose (push legs ride
#          agent-deploy); no blanket git push deny row on the single block.
#   P5[AC1] the canonical never-advance-main floor deny rows are present.
#
# Usage:
#   bash tests/agent-perms/ad-379-dep-coord.sh        # P1..P5
#   bash tests/agent-perms/ad-379-dep-coord.sh P3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/subagents/agent-coord.md"
GEN=".opencode/agents/agent-coord.md"
OLD=".rulesync/subagents/agent-dep-coord.md"
OLD_GEN=".opencode/agents/agent-dep-coord.md"
RC=".rulesync/skills/agents-role-coord/SKILL.md"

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
  [ ! -f "$OLD" ] || fail "P1[AC1]: $OLD still present — agent-dep-coord is deleted"
  [ ! -f "$OLD_GEN" ] || fail "P1[AC1]: $OLD_GEN still present — regenerate deletes the twin"
  [ -f "$SRC" ] || fail "P1[AC1]: $SRC missing — the single coord is the Dependency-mode carrier"
  [ -f "$GEN" ] || fail "P1[AC1]: $GEN missing — regenerate carries the mirror"
  ok "P1[AC1]: agent-dep-coord gone; agent-coord present source + mirror"
fi

for arm in p2 p3 p4 p5; do
  want "$arm" || continue
  [ -f "$SRC" ] || fail "$arm[AC1]: $SRC missing (P1 owns the miss)"
done

if want p2; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "P2[AC1]: the subagent roster is not the eight-row roster with question allowed (no agent-dep-mgr)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    subs = sorted(p["resource"] for p in perms
                  if p.get("action") == "subagent" and p.get("effect") == "allow")
    # AD-504 C04: agent-test deleted from the roster.
    if subs != sorted(["agent-plan", "agent-dev", "dev", "agent-review", "agent-research", "agent-explore", "agent-deploy"]):
        print(f"{path}: subagent allows {subs}, want the seven-row roster (no agent-dep-mgr, no agent-test)"); sys.exit(1)
    if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
        print(f"{path}: no explicit question allow (repo hard rule)"); sys.exit(1)
PY
  ok "P2[AC1, re-pinned AD-504 C04]: subagent allows exactly the seven-row roster (no dep-mgr, no agent-test), question allowed"
fi

if want p3; then
  python3 - "$SRC" "$GEN" <<'PY' || fail "P3[AC1]: the board surface is not kept — dev-boards* + pipeline_claim/release/status rows"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    acts = [(str(p.get("action")), str(p.get("resource", "*")), str(p.get("effect"))) for p in perms]
    if not any(a.startswith("dev-boards") and e == "allow" for a, _, e in acts):
        print(f"{path}: no dev-boards* allow"); sys.exit(1)
    for verb in ("pipeline_claim", "pipeline_release", "pipeline_status"):
        if not any(a == verb and e == "allow" for a, _, e in acts):
            print(f"{path}: missing the {verb} allow row"); sys.exit(1)
PY
  ok "P3[AC1]: dev-boards* + the registration trio kept (board surface per Q5)"
fi

if want p4; then
  python3 - "$SRC" <<'PY' || fail "P4[AC1]: a blanket git push deny row exists — the Dependency push law is launch prose, not a row"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
bad = [r for r in perms if r.get("action") == "shell" and r.get("resource") in ("git push*", "git *push*") and r.get("effect") == "deny"]
if bad:
    print(f"blanket push deny rows present: {bad}"); sys.exit(1)
PY
  python3 - "$RC" <<'PY' || fail "P4[AC1]: Dependency mode is not coord commit-only with push legs riding agent-deploy"
import sys
text = open(sys.argv[1]).read()
sec = text[text.find("## Dependency mode"):]
if "coord commit-only" not in text:
    print("Coord-mode section lacks the Dependency commit-only law"); sys.exit(1)
for needle in ("agent-deploy", "push legs"):
    if needle not in sec:
        print(f"Dependency mode section lacks {needle!r}"); sys.exit(1)
PY
  ok "P4[AC1]: Dependency mode is commit-only prose, push legs ride agent-deploy, no blanket push deny row"
fi

if want p5; then
  python3 - "$SRC" <<'PY' || fail "P5[AC1]: the canonical floor's load-bearing deny spellings are missing"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
denies = {(str(p.get("resource")), str(p.get("effect")))
          for p in perms if p.get("action") == "shell"}
for want_r in ("git checkout main*", "git update-ref*", "git symbolic-ref*",
               "git push*main*", "git push*HEAD:main*"):
    if (want_r, "deny") not in denies:
        print(f"floor spelling missing: {want_r} deny"); sys.exit(1)
PY
  ok "P5[AC1]: the canonical floor's load-bearing deny spellings present"
fi

printf 'PASS: ad-379-dep-coord checks (%d ok)\n' "$checks"