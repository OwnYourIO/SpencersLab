#!/usr/bin/env bash
# AD-478 C04 role-skill rename + firewall contract.
# Pins chunks/C04.md "## Tests" + AC1-AC4: the nine pipeline-role-* skills
# become flat agents-role-<role>/ siblings (agents-role-<role>), agents-role-explore
# is created with agent-explore as its only loader, every agent-* source
# denies exactly the agents-role-* contracts that are not its own (derived
# from the directory listing, never by eye), the standalone role-* bake-in
# assessment is recorded, and no live /pipeline-role- reference remains.
#
# Red posture: DESIGNED RED until C04 dev renames. The firewall arm is
# directory-driven: it reads .rulesync/skills/agents-role-*/ so a new
# tenth role (explore) joins the deny sets automatically.
#
# Usage: bash tests/agents-role-rename/surface.sh            # t1..t5
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

DECISIONS=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/DECISIONS.md"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/agents-role-rename-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

ROLES=(coord dependency deploy dev fuser plan research review test explore)

# --- t1: nine old dirs gone, ten flat role dirs present ----------------------
if want t1; then
  for old in pipeline-role-coord pipeline-role-dependency pipeline-role-deploy pipeline-role-dev pipeline-role-fuser pipeline-role-plan pipeline-role-research pipeline-role-review pipeline-role-test; do
    [ ! -d ".rulesync/skills/$old" ] || fail "t1[C04 AC1]: .rulesync/skills/$old still exists"
    [ ! -d ".opencode/skills/$old" ] || fail "t1[C04 AC1]: generated twin .opencode/skills/$old still exists"
  done
  python3 - "${ROLES[@]}" <<'PY' || fail "t1[C04 AC1]: a flat agents-role-* skill is missing or misnamed (want agents-role-<role>)"
import re, sys
for role in sys.argv[1:]:
    for root in (".rulesync/skills", ".opencode/skills"):
        p = f"{root}/agents-role-{role}/SKILL.md"
        try: text = open(p).read()
        except FileNotFoundError:
            print(f"{p} missing"); sys.exit(1)
        m = re.match(r"^---\n(.*?)\n---", text, re.S)
        got = re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else None
        if got != f"agents-role-{role}":
            print(f"{p}: name={got!r}, want agents-role-{role}"); sys.exit(1)
PY
  ok "t1[C04 AC1]: nine pipeline-role-* gone; ten flat agents-role-* dirs exist (source+mirror) with agents-role-<role> names"
fi

# --- t2: firewall — every source denies exactly the not-its-own roles --------
if want t2; then
  python3 - .rulesync/subagents .rulesync/skills <<'PY' || fail "t2[C04 AC2]: the agents-role-* firewall is broken (reason above) — deny sets must be the other nine, derived from the directory listing"
import glob, os, re, sys, yaml
sub, skills = sys.argv[1], sys.argv[2]
roles = sorted(os.path.basename(os.path.dirname(p))
               for p in glob.glob(os.path.join(skills, "agents-role-*", "SKILL.md")))
if len(roles) != 10:
    print(f"expected ten role skills, found {len(roles)}: {roles}"); sys.exit(1)
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
def own(name):
    stem = name[:-3]
    if stem in ("admin", "dev", "planner", "review"):
        return None  # standalone: no pipeline role contract
    if stem in ("agent-board-coord", "agent-variant-coord", "agent-dep-coord"):
        return "agents-role-coord"
    if stem == "agent-dep-mgr":
        return "agents-role-dependency"
    cand = "agents-role-" + stem.removeprefix("agent-")
    return cand if cand in roles else None  # agent-board / agent-card-reconcile and standalone admin/dev/planner/review: contract-less
bad = []
for path in sorted(glob.glob(os.path.join(sub, "*.md"))):
    name = os.path.basename(path)
    denies = {str(r.get("resource", "")) for r in perms(path)
              if r.get("action") == "skill" and r.get("effect") == "deny"
              and str(r.get("resource", "")).startswith("agents-role-")}
    if "agents-role-*" in denies or "*" in denies:
        bad.append(f"{name}: wildcard skill deny — the firewall is role-scoped, not blanket"); continue
    for role in roles:
        if role == own(name):
            if role in denies: bad.append(f"{name}: denies its OWN role skill {role}")
        elif role not in denies:
            bad.append(f"{name}: does not deny the not-its-own role {role}")
if bad:
    print("; ".join(bad)); sys.exit(1)
print(f"ok: {len(roles)} role skills, per-agent deny sets role-scoped (own excluded, others covered)")
PY
  ok "t2[C04 AC2]: every source (18) denies exactly the not-its-own agents-role-* contracts (directory-driven), no wildcard"
fi

# --- t3: role-explore loader pin is exact --------------------------------------
if want t3; then
  grep -q 'agents-role-explore' .rulesync/skills/agents-role-explore/SKILL.md \
    || fail "t3[C04]: role-explore skill does not name its agents-role-explore identity"
  grep -qF 'agent-explore' .rulesync/skills/agents-role-explore/SKILL.md \
    || fail "t3[C04]: role-explore frontmatter does not pin agent-explore as its loader"
  grep -qE '^\s*/agents-role-explore\s*$' .rulesync/subagents/agent-explore.md \
    || fail "t3[C04]: agent-explore does not MUST-load /agents-role-explore"
  others=$(grep -lE '^\s*/agents-role-explore\s*$' .rulesync/subagents/*.md 2>/dev/null | grep -v 'agent-explore.md' || true)
  [ -z "$others" ] || fail "t3[C04]: agents-role-explore is loaded by other agents too ($others) — agent-explore must be its only loader"
  ok "t3[C04]: agents-role-explore exists, agent-explore is its only loader"
fi

# --- t4: standalone role-* stay, bake-in assessment recorded -------------------
if want t4; then
  for role in role-dev role-planner role-review role-admin; do
    [ -d ".rulesync/skills/$role" ] || fail "t4[C04 AC3]: standalone $role was renamed or removed — Q2 leaves role-* unchanged"
  done
  grep -qi 'bake-in' "$DECISIONS" \
    || fail "t4[C04 AC3]: DECISIONS.md carries no role-* bake-in assessment (Q2: leave unchanged, document the overlap)"
  grep -q 'role-dev' "$DECISIONS" && grep -q 'role-planner' "$DECISIONS" \
    || fail "t4[C04 AC3]: bake-in assessment omits the pipeline-role vs role-* overlap pairs (dev/plan/review, role-admin with no counterpart)"
  grep -qi 'never share\|never-share\|no.*pipeline counterpart\|no pipeline counterpart' "$DECISIONS" \
    || fail "t4[C04 AC3]: assessment does not state the never-share-an-agent rule / role-admin has no pipeline counterpart"
  ok "t4[C04 AC3]: standalone role-* unchanged; bake-in overlap assessment recorded in DECISIONS.md"
fi

# --- t5: no live /pipeline-role- reference; generated tree in sync --------------
if want t5; then
  hits=$(grep -rnE '^\s*/pipeline-role-' .rulesync/subagents/ .rulesync/commands/ .agents/loops/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t5[C04 AC1]: live /pipeline-role- MUST-load lines remain: $hits"
  hits=$(grep -rn 'pipeline-role-' .rulesync/ .opencode/skills/ .opencode/agents/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t5[C04 AC1]: old pipeline-role- names remain in the generated/live surfaces: $hits"
  rulesync generate --check >/dev/null 2>&1 \
    || fail "t5[C04 AC4]: rulesync generate --check fails — generated twins out of sync"
  ok "t5[C04]: no live /pipeline-role- reference; rulesync generate --check passes"
fi

printf 'PASS: agents-role-rename checks (%d ok)\n' "$checks"