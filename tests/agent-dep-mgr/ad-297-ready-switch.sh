#!/usr/bin/env bash
# AD-297 C02 contract suite (2026/2026-12-ad-297-chore-renovate-auto-update,
# chunks/C02.md "## Tests", AC1-AC5). The contract: the dep-mgr
# grows ONE bounded duty — on a SAFE verdict for a draft shortlist PR, strip
# the `WIP: ` title prefix via PATCH /pulls/{index} on the existing allowed
# curl channel — added to, never substituted for, the comment duty and the
# never-merge/close/rebase hard rule (which survives byte-intact). The agent
# source's permission block gains ZERO new allow/deny rows (the ready-flip
# rides the curl + git-credential-fill rows already there; comment-only
# change), and sources + generated mirrors stay rulesync-current.
#
# The duty's origin citation is AD-296 C12 (cite, never restate — the card's
# interlock law).
#
# AC trace: G1[AC2 duty + hard rule coexist] G2[AC4 citation] G3[AC3
# permission block diff-shape] G4[AC1 rulesync currency] G5[AC2 duty wording
# in source + mirror].
#
# C02's Q2 guard arm (chunks/C02.md "Arm (if Q2 ruling is NO)") is NOT
# ACTIVE: the 2026-12-18 batched round ruled Q2 YES (DECISIONS.md), so the
# chunk lands and the suite pins the landed shape, not the void.
#
# Designed-RED at test-write: the skill/agent text carries no ready-switch
# duty yet (G1/G2/G5 redden until dev lands C02). G3 is a green-today
# regression guard (permissions equal base today; a future added row reddens
# it) and G4 pins rulesync currency at all times.
#
# Usage:
#   bash tests/agent-dep-mgr/ad-297-ready-switch.sh        # G1..G5
#   bash tests/agent-dep-mgr/ad-297-ready-switch.sh G3     # subset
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

# --- G1: the ready-switch duty AND the never-merge hard rule coexist (AC2) -----
if want g1; then
  python3 - "$SKILL" <<'PY' || \
    fail "G1[AC2]: agents-role-dependency must carry the ready-switch duty (SAFE verdict on a draft shortlist PR => strip the WIP title prefix via the curl channel) AND keep the never-merge hard rule verbatim — added, never substituted"
import re, sys
text = open(sys.argv[1]).read()
hard = "Never merge, close or rebase a renovate PR"
if hard not in text:
    print(f'hard rule {hard!r} missing or reworded', file=sys.stderr)
    sys.exit(1)
if 'WIP' not in text:
    print('no WIP title-prefix duty sentence', file=sys.stderr)
    sys.exit(1)
if not re.search(r'(?i)ready[- ]?(switch|flip)|flip[^.]{0,40}ready', text):
    print('no ready-switch/ready-flip duty wording', file=sys.stderr)
    sys.exit(1)
if not re.search(r'(?i)pulls/\{?index|PATCH[^.]{0,80}pulls|curl[^.]{0,80}pulls', text):
    print('duty does not name the PATCH /pulls channel it rides', file=sys.stderr)
    sys.exit(1)
PY
  ok "G1[AC2]: ready-switch duty present and the never-merge hard rule byte-intact"
fi

# --- G2: the duty's origin cites AD-296 C12 (AC4) ----------------------------------
if want g2; then
  python3 - "$SKILL" <<'PY' || \
    fail "G2[AC4]: the skill must cite AD-296 C12 (and this ticket) for the duty's origin — the cite-never-restate interlock law"
import sys
text = open(sys.argv[1]).read()
if 'AD-296' not in text or 'C12' not in text:
    print('skill does not cite AD-296 C12', file=sys.stderr)
    sys.exit(1)
if 'AD-297' not in text:
    print('skill does not cite AD-297 (the ticket the duty rides)', file=sys.stderr)
    sys.exit(1)
PY
  ok "G2[AC4]: duty cites AD-296 C12 + AD-297"
fi

# --- G3: permission block byte-identical to base except comments (AC3) -------------
if want g3; then
  python3 - "$ADM" "$BASE" <<'PY' || \
    fail "G3[AC3]: agent-dep-mgr's permission block changed beyond comments — C02 adds no rows; the ready-flip rides the existing curl + git-credential-fill rows"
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
  ok "G3[AC3]: permission block equal to branch-base modulo comments — zero new rows"
fi

# --- G4: rulesync currency (AC1) -------------------------------------------------------
if want g4; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "G4[AC1]: rulesync generate --check dirty — C02 commits sources + generated output together"
  ok "G4[AC1]: rulesync generate --check clean"
fi

# --- G5: the duty sentence reaches the agent description, source AND mirror (AC2) ----
if want g5; then
  for f in "$ADM" "$ADM_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G5[AC2]: $f does not carry the ready-flip duty in its frontmatter description (the one-sentence duty the C02 task adds; the mirror regenerates with it)"
import re, sys
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, f"{sys.argv[1]}: no frontmatter"
desc = m.group(1)
if 'WIP' not in desc:
    print(f'{sys.argv[1]}: no WIP ready-flip duty in the frontmatter description', file=sys.stderr)
    sys.exit(1)
PY
  done
  ok "G5[AC2]: duty wording present in agent source + generated mirror"
fi

printf 'PASS: ad-297-ready-switch checks (%d ok)\n' "$checks"