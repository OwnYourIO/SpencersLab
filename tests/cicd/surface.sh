#!/usr/bin/env bash
# AD-478 C06 cicd parent contract.
# Pins chunks/C06.md "## Tests" + AC1-AC3 (fix round: flat-sibling form):
# skills/cicd parent + four flat cicd-<source> sibling subskills +
# references/expectations.md, the four old top-level entry points gone,
# no pipeline process language in the cicd tree,
# MUST-loads re-routed to /cicd + /cicd-<source>, and the helm
# references/ deep-dives moved with their source.
#
# Red posture: DESIGNED RED until C06 dev builds the cicd tree.
#
# Usage: bash tests/cicd/surface.sh            # t1..t5
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/cicd-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

SOURCES=(helm-chart-creation container-creation renovate-changelog dependency-management)

# --- t1: parent + four flat-sibling subskills, old entry points gone ----------
if want t1; then
  python3 - "${SOURCES[@]}" <<'PY' || fail "t1[C06 AC1]: cicd parent or a nested subskill is missing/misnamed (want cicd-<source>)"
import re, sys
def name_of(p):
    try: text = open(p).read()
    except FileNotFoundError:
        print(f"{p} missing"); return None
    m = re.match(r"^---\n(.*?)\n---", text, re.S)
    return re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else None
if name_of("skills/cicd/SKILL.md") != "cicd":
    print("skills/cicd/SKILL.md name is not 'cicd'"); sys.exit(1)
for src in sys.argv[1:]:
    if name_of(f"skills/cicd-{src}/SKILL.md") != f"cicd-{src}":
        print(f"skills/cicd-{src}/SKILL.md name is not cicd-{src}"); sys.exit(1)
PY
  for src in "${SOURCES[@]}"; do
    [ ! -d "skills/$src" ] || fail "t1[C06 AC1]: top-level skills/$src still exists — the four entry points are removed"
    [ ! -d "skills/cicd/$src" ] || fail "t1[C06 AC1]: skills/cicd/$src still exists — the fix round flattens the subskills to skills/cicd-$src/ siblings"
  done
  [ -d skills/llama-swap ] && [ -d skills/seaweedfs-debug ] \
    || fail "t1[C06 AC1]: untouched skills/ siblings (llama-swap, seaweedfs-debug) must survive the cicd fold"
  ok "t1[C06 AC1]: cicd parent + four flat cicd-<source> sibling subskills exist; old entry points and nested homes gone, other skills untouched"
fi

# --- t2: expectations reference carries the repo quality bar -------------------
if want t2; then
  EXP="skills/cicd/references/expectations.md"
  [ -f "$EXP" ] || fail "t2[C06]: $EXP missing — the card's expectations live here as a reference, not a loadable skill (Q8)"
  grep -qiE 'hand-bump|never bump|no hand' "$EXP" \
    || fail "t2[C06]: expectations.md does not carry the no-hand-bumped-versions rule"
  grep -qi 'ArgoCD' "$EXP" && grep -qiE 'kubectl apply' "$EXP" \
    || fail "t2[C06]: expectations.md does not carry the ArgoCD-only rule (never kubectl apply)"
  grep -q 'ExternalSecret' "$EXP" && grep -qi 'Bitwarden' "$EXP" \
    || fail "t2[C06]: expectations.md does not carry the ExternalSecret + Bitwarden secrets rule"
  grep -q 'cicd' skills/cicd/SKILL.md \
    || fail "t2[C06]: cicd parent does not point at its expectations reference"
  ok "t2[C06]: expectations.md carries pinning, ArgoCD-only and ExternalSecret/Bitwarden expectations"
fi

# --- t3: no pipeline process language in the cicd tree ------------------------
if want t3; then
  hits=$(grep -rn 'pipeline_claim\|RESULT\|chunk' skills/cicd/ skills/cicd-helm-chart-creation/ skills/cicd-container-creation/ skills/cicd-renovate-changelog/ skills/cicd-dependency-management/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t3[C06 AC2]: process language leaked into the cicd tree (tool use only; process lives in agents-role-*): $hits"
  ok "t3[C06 AC2]: cicd parent + flat cicd-<source> siblings carry no pipeline_claim / RESULT / chunk process language"
fi

# --- t4: MUST-loads re-routed, no bare old names -------------------------------
if want t4; then
  hits=$(grep -rnE '^\s*/(helm-chart-creation|container-creation|renovate-changelog|dependency-management)\s*$' .rulesync/subagents/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t4[C06 AC3]: bare old-skill MUST-load lines remain in subagents: $hits"
  grep -qE '^\s*/cicd\s*$' .rulesync/subagents/agent-dev.md \
    || fail "t4[C06 AC3]: agent-dev does not load /cicd + a cicd-<source> subskill"
  grep -qE '^\s*/cicd-helm-chart-creation\s*$' .rulesync/subagents/agent-dev.md \
    || fail "t4[C06 AC3]: agent-dev does not load /cicd-helm-chart-creation for chart work"
  grep -qE '^\s*/cicd-dependency-management\s*$' .rulesync/subagents/agent-dep-mgr.md \
    || fail "t4[C06 AC3]: agent-dep-mgr does not load /cicd-dependency-management"
  grep -qE '^\s*/agents-role-dependency\s*$' .rulesync/subagents/agent-dep-mgr.md \
    || fail "t4[C06 AC3]: agent-dep-mgr does not load /agents-role-dependency (the duty home; the subskill cites it, never duplicates)"
  ok "t4[C06 AC3]: MUST-loads read /cicd + /cicd-<source>; dep-mgr pairs the subskill with agents-role-dependency"
fi

# --- t5: helm deep-dives moved with the source --------------------------------
if want t5; then
  refs=$(ls skills/cicd-helm-chart-creation/references/ 2>/dev/null | wc -l)
  [ "$refs" -ge 5 ] || fail "t5[C06]: helm-chart-creation references/ has $refs files — the five deep-dives must move with the source"
  [ -f skills/cicd-helm-chart-creation/references/chart-templates.md ] \
    || fail "t5[C06]: chart-templates.md did not move to skills/cicd-helm-chart-creation/references/"
  ok "t5[C06]: helm-chart-creation deep-dives moved intact with the flat sibling"
fi

printf 'PASS: cicd checks (%d ok)\n' "$checks"