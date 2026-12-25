#!/usr/bin/env bash
# AD-478 C12 third-party ci-cd supersession contract (read-only).
# Pins chunks/C12.md "## Tests" + AC1-AC3: .agents/skills/ci-cd and
# skills-lock.json are byte-unchanged (git-clean against HEAD, lock
# entry pinned by source + computedHash recorded at authoring time),
# the cicd parent carries the supersession section, and no agent
# source MUST-loads bare ci-cd for repo work.
#
# Red posture: t1/t3 are HOLD (the vendored skill is untouched today);
# t2 is DESIGNED RED until C06/C12 dev adds the supersession section
# to skills/cicd/SKILL.md.
#
# Usage: bash tests/third-party-ci-cd/surface.sh            # t1..t3
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-3]$ ]] || fail "unknown check id '$a' (expected t1..t3)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: vendored skill + lockfile byte-unchanged ------------------------------
if want t1; then
  python3 - <<'PY' || fail "t1[C12 AC1]: skills-lock.json ci-cd entry drifted from the recorded pin (source ahmedasmar/devops-claude-skills, computedHash bec1f79d...) — the lockfile is read-only in this run"
import json, sys
entry = json.load(open("skills-lock.json"))["skills"].get("ci-cd")
if not entry or entry.get("source") != "ahmedasmar/devops-claude-skills":
    print(f"ci-cd entry missing or source drifted: {entry}"); sys.exit(1)
if entry.get("computedHash") != "bec1f79d1209f2a6d256f0e1d5ee2a939d757ef4fdac65dbf1cd47560ea9ae7a":
    print(f"computedHash drifted: {entry.get('computedHash')}"); sys.exit(1)
PY
  dirty=$(git status --porcelain -- .agents/skills/ci-cd skills-lock.json || true)
  [ -z "$dirty" ] || fail "t1[C12 AC1]: vendored ci-cd / skills-lock.json is dirty ($dirty) — 'absorb' means govern, never edit"
  ok "t1[C12 AC1]: .agents/skills/ci-cd byte-unchanged, skills-lock.json entry pinned"
fi

# --- t2: cicd parent carries the supersession section --------------------------
if want t2; then
  [ -f skills/cicd/SKILL.md ] || fail "t2[C12]: skills/cicd/SKILL.md missing — C06 builds the parent this section lands in"
  grep -q '## Third-party ci-cd' skills/cicd/SKILL.md \
    || fail "t2[C12]: cicd parent has no '## Third-party ci-cd' supersession section"
  grep -q 'skills-lock.json' skills/cicd/SKILL.md \
    || fail "t2[C12]: supersession section does not name the read-only provenance (skills-lock.json entry)"
  grep -qi 'load `cicd`' skills/cicd/SKILL.md \
    || fail "t2[C12]: supersession section does not state the load-order rule (cicd + cicd-<source> first for repo work)"
  ok "t2[C12]: cicd parent names the vendored skill, its provenance, and the load-order supersession rule"
fi

# --- t3: no agent source MUST-loads bare ci-cd ---------------------------------
if want t3; then
  hits=$(grep -rnE '^\s*/ci-cd\s*$' .rulesync/subagents/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t3[C12 AC3]: an agent source MUST-loads bare /ci-cd for repo work: $hits"
  ok "t3[C12 AC3]: no agent source MUST-loads bare ci-cd (cicd* wins by load order)"
fi

printf 'PASS: third-party-ci-cd checks (%d ok)\n' "$checks"