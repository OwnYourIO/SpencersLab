#!/usr/bin/env bash
# AD-347 routing posture, re-pinned by AD-504 C03.
#
# The AD-296 C12 "coord launches agent-dep-mgr ONLY on request" posture was
# amended by AD-347 (coord routes dep work by default), and AD-504 C03
# re-homes that routing: Dependency-mode dep work launches agent-review as
# review-dependency + agent-deploy verification, the coord merges the dep
# lane only, and the nightly walk is the scheduled agent-review run. No
# agent-dep-mgr launch remains anywhere in the coord surface.
#
# AC trace: G1 old posture gone, G2 new Dependency-mode routing in
# agents-role-coord + the coord frontmatter (no dep-mgr row), G3 nightly
# walk is the scheduled run's, G4 RETIRED (pre-rename coord sources),
# G5 rulesync currency.
#
# Usage:
#   bash tests/agent-dep-mgr/ad-347-routing-posture.sh        # G1..G5
#   bash tests/agent-dep-mgr/ad-347-routing-posture.sh G3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SK=".rulesync/skills/agents-role-coord/SKILL.md"
SKG=".opencode/skills/agents-role-coord/SKILL.md"
COORD_SRC=".rulesync/subagents/agent-coord.md"
COORD_GEN=".opencode/agents/agent-coord.md"
LOOP=".agents/loops/renovate-followup.md"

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

# --- G1: the old posture wording is GONE everywhere ---------------------------
if want g1; then
  hits=$(grep -rnE "ONLY on request|ONLY as a launch you make on request" \
           .rulesync "$LOOP" 2>/dev/null || true)
  [ -z "$hits" ] \
    || fail "G1[AC1]: the AD-296 C12 posture wording survives at:
$hits"
  ok "G1[AC1]: no 'ONLY on request' posture left in the coord surface"
fi

# --- G2: Dependency-mode routing, source AND mirror --------------------------
if want g2; then
  for f in "$SK" "$SKG"; do
    python3 - "$f" <<'PY' || \
      fail "G2[AC1]: $f does not route Dependency-mode work to agent-review (review-dependency) + agent-deploy"
import sys
text = open(sys.argv[1]).read()
sec = text[text.find("## Dependency mode"):]
for needle in ("review-dependency", "agent-review", "agent-deploy", "plan", "merge"):
    if needle not in sec:
        print(f"Dependency mode section lacks {needle!r}"); sys.exit(1)
if "agent-dep-mgr" in sec and "no `agent-dep-mgr` row" not in sec:
    print("Dependency mode section still launches agent-dep-mgr"); sys.exit(1)
PY
  done
  python3 - "$COORD_SRC" "$COORD_GEN" <<'PY' || \
    fail "G2[AC1]: the coord frontmatter carries a dep-mgr row or lost its agent-review row"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    if any(r.get("action") == "subagent" and r.get("resource") == "agent-dep-mgr" for r in rows):
        print(f"{path}: subagent row for the deleted agent-dep-mgr"); sys.exit(1)
    if not any(r.get("action") == "subagent" and r.get("resource") == "agent-review" and r.get("effect") == "allow" for r in rows):
        print(f"{path}: agent-review row missing"); sys.exit(1)
PY
  ok "G2[AC1]: Dependency-mode routing to agent-review (review-dependency) + agent-deploy; no dep-mgr row on the coord"
fi

# --- G3: the nightly walk is the scheduled run's -----------------------------
if want g3; then
  python3 - "$LOOP" <<'PY' || \
    fail "G3[AC2]: the nightly walk is not the scheduled agent-review run (approve-only, no coord present)"
import re, sys
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "no frontmatter"
if not re.search(r"(?m)^agent:\s*agent-review$", m.group(1)):
    print("loop agent is not agent-review"); sys.exit(1)
body = m.group(2)
if "review-dependency" not in body or "agent-review" not in body:
    print("body does not run the review-dependency walk"); sys.exit(1)
if not re.search(r"(?i)never merge", body):
    print("body does not state approve-only (never merge)"); sys.exit(1)
if not re.search(r"(?i)no coord present|no coordinator", body):
    print("body does not state the scheduled run has no coord present"); sys.exit(1)
PY
  grep -qi 'nightly walk' "$SK" || fail "G3[AC2]: agents-role-coord does not name the nightly walk as the scheduled run's"
  ok "G3[AC2]: nightly walk is the scheduled agent-review run (approve-only, no coord present)"
fi

# --- G4: RETIRED with AD-386 C04 ------------------------------------------
if want g4; then
  ok "G4[AC4]: RETIRED with AD-386 C04 — the frozen pre-rename sources no longer exist; the live contract rides tests/agent-perms"
fi

# --- G5: rulesync currency -----------------------------------------------------
if want g5; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "G5[AC5]: rulesync generate --check dirty — sources + generated output land together"
  ok "G5[AC5]: rulesync generate --check clean"
fi

printf 'PASS: ad-347-routing-posture checks (%d ok)\n' "$checks"