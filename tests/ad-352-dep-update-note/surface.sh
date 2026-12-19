#!/usr/bin/env bash
# AD-352 dep-update-note surface suite (agent-test, 2026-12-18).
#
# Pins C01's "## Tests": the AD-352 no-commit law ("a dependency update that
# needs NO functional code changes for tests to pass — change confined to
# tests and/or context — is NOT committed; findings go on the PR as a
# comment") authored ONCE in pipeline-conventions Committers' laws, cited
# (never restated) from the three role skills, the two agent sources and
# overview.md — plus the plan Commands gates (rulesync generate --check,
# aislop ci --changes, tests/agent-perms).
#
# AC trace: t1[C01 AC1 — the law's authored text: AD-352/2026-12-18 citation,
# ruled trigger wording (reading A), the three named agents, the no-commit
# behavior, the PR-comment deliverable, the RESULT+card-comment degrade
# clause — inside the Committers' laws section, source AND generated mirror]
# t2[C01 Tests — single-authority proof: the trigger phrase occurs exactly
# once across ALL .rulesync/ sources; this is also AC2's no-restatement
# negative, since any restatement would break the count]
# t3[C01 AC2 — each cite surface names the law's home: AD-352 AND the
# "Committers' laws" section name, in all six .rulesync sources]
# t4[C01 AC3 — rulesync generate --check clean + the four touched skill
# source/mirror body pairs in parity (regenerated, never hand-edited)]
# t5[C01 AC4 — npx aislop ci --changes: no error-severity findings]
# t6[C01 AC5 — tests/agent-perms/surface.sh exit 0: prose-only change, no
# permission-row drift]
#
# Red posture: t1/t2/t3 are DESIGNED RED until C01 dev lands the law and the
# cites (no AD-352 text exists in .rulesync/ at base). t4/t6 are green at
# base and HOLD — they fail only on breach. t5 runs the repo's own gate.
# The wording is dev's; these needles are the contract.
#
# Offline-deterministic text pins plus the plan Commands gates; no server.
#
# Usage:
#   bash tests/ad-352-dep-update-note/surface.sh            # t1..t6
#   bash tests/ad-352-dep-update-note/surface.sh t3 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PC_SRC=".rulesync/skills/pipeline-conventions/SKILL.md"
PC_GEN=".opencode/skills/pipeline-conventions/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
DP_SRC=".rulesync/skills/pipeline-role-deploy/SKILL.md"
DP_GEN=".opencode/skills/pipeline-role-deploy/SKILL.md"
DQ_SRC=".rulesync/skills/pipeline-role-dependency/SKILL.md"
DQ_GEN=".opencode/skills/pipeline-role-dependency/SKILL.md"
DM_SRC=".rulesync/subagents/agent-dep-mgr.md"
DA_SRC=".rulesync/subagents/agent-deploy.md"
OV_SRC=".rulesync/rules/overview.md"

# The six cite surfaces (C01 Tasks T2-T6). overview.md generates AGENTS.md,
# not a 1:1 mirror, so the cites are pinned on the sources; AGENTS.md
# currency rides t4's generate --check.
CITE_FILES=("$RC_SRC" "$DP_SRC" "$DQ_SRC" "$DM_SRC" "$DA_SRC" "$OV_SRC")

# The ruled trigger wording (reading A, owner 2026-12-18): "no functional
# code needed, tests/context only". One needle, two spellings of the same
# ruled phrase — the count in t2 is what proves single authorship.
TRIGGER_RE='no functional code|confined to tests and/or context'

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad352-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-6])$ ]] || fail "unknown check id '$a' (expected t1..t6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: the law is authored in pipeline-conventions Committers' laws (AC1) ---
if want t1; then
  for f in "$PC_SRC" "$PC_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "t1[C01 AC1]: $f carries no AD-352 no-commit law in its Committers' laws section (designed red until C01 dev lands it)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"^## Committers' laws\n(.*?)(?=^## )", text, re.S | re.M)
if not m:
    print(f"{sys.argv[1]}: no Committers' laws section"); sys.exit(1)
sec = m.group(1).lower()
need = {
    "AD-352 card cite": r"ad-352",
    "owner-ask date": r"2026-12-18",
    "ruled trigger wording (reading A)": r"no functional code|confined to tests and/or context",
    "coord family": r"coord",
    "agent-deploy": r"agent-deploy",
    "agent-dep-mgr": r"agent-dep-mgr",
    "no-commit behavior": r"not commit|no[- ]commit|withhold|commits nothing",
    "PR-comment deliverable": r"comment",
    "degrade clause (RESULT + card comment)": r"result[^.\n]{0,120}card comment|degrade",
}
missing = [name for name, pat in need.items() if not re.search(pat, sec)]
if missing:
    print("missing: " + "; ".join(missing)); sys.exit(1)
PY
  done
  ok "t1[C01 AC1]: the no-commit law is authored in pipeline-conventions Committers' laws (source + mirror): AD-352 cite, ruled trigger, three named agents, no-commit behavior, PR-comment deliverable, RESULT+card-comment degrade"
fi

# --- t2: single-authority proof — trigger phrase exactly once in .rulesync/ ---
if want t2; then
  hits=$(grep -rniE "$TRIGGER_RE" .rulesync/ | wc -l || true)
  where=$(grep -rlniE "$TRIGGER_RE" .rulesync/ | tr '\n' ' ' || true)
  [ "$hits" -eq 1 ] || fail "t2[C01 Tests]: the ruled trigger wording occurs $hits times across .rulesync/ (files: $where) — the law is single-authored in pipeline-conventions Committers' laws and cited nowhere restated (exactly 1 expected; 0 = not yet landed, >1 = a restatement)"
  echo "$where" | grep -q "pipeline-conventions/SKILL.md" \
    || fail "t2[C01 Tests]: the single trigger hit is outside pipeline-conventions/SKILL.md — the law's home is wrong"
  ok "t2[C01 Tests]: the trigger phrase appears exactly once in .rulesync/ — single authority holds (this is also AC2's no-restatement negative)"
fi

# --- t3: every cite surface names the law's home (AC2) ------------------------
if want t3; then
  for f in "${CITE_FILES[@]}"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "t3[C01 AC2]: $f does not cite the AD-352 law's home (designed red until C01 dev lands the cites)"
import sys
text = open(sys.argv[1], encoding="utf-8").read()
low = text.lower()
if "ad-352" not in low:
    print(f"{sys.argv[1]}: no AD-352 cite"); sys.exit(1)
if "committers' laws" not in low:
    print(f"{sys.argv[1]}: does not name the Committers' laws home"); sys.exit(1)
PY
  done
  ok "t3[C01 AC2]: all six cite surfaces (role-coord, role-deploy, role-dependency, agent-dep-mgr, agent-deploy, overview) name the law's home — AD-352 cite beside the Committers' laws section name, law text stays single-authored (t2 pins the negative)"
fi

# --- t4: rulesync generate --check + touched-pair body parity (AC3) ----------
if want t4; then
  for pair in "$PC_SRC:$PC_GEN" "$RC_SRC:$RC_GEN" "$DP_SRC:$DP_GEN" "$DQ_SRC:$DQ_GEN"; do
    src="${pair%%:*}"; gen="${pair##*:}"
    [ -f "$gen" ] || fail "harness: $gen missing"
    python3 - "$src" "$gen" <<'PY' || fail "t4[C01 AC3]: $gen body diverges from $src — regenerate, never hand-edit"
import re, sys
def body(p):
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).lstrip("\n").rstrip("\n")
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print(f"{sys.argv[2]} body differs from {sys.argv[1]}"); sys.exit(1)
PY
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t4[C01 AC3]: rulesync not resolvable here — generate --check + idempotence skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t4[C01 AC3]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    git status --porcelain >"$TMP/before.txt"
    timeout 300 $RS generate >"$TMP/rs2.log" 2>&1 \
      || { tail -n 15 "$TMP/rs2.log" >&2; fail "t4[C01 AC3]: rulesync generate failed"; }
    git status --porcelain >"$TMP/after.txt"
    diff "$TMP/before.txt" "$TMP/after.txt" >/dev/null \
      || fail "t4[C01 AC3]: the second rulesync generate is NOT a no-op — the tree moved on regen"
    ok "t4[C01 AC3]: generate --check clean, second generate a no-op, touched skill pair bodies in parity"
  fi
fi

# --- t5: aislop ci --changes — no error-severity findings (AC4) --------------
if want t5; then
  AS=""
  if npx --no-install aislop --version >/dev/null 2>&1; then AS="npx --no-install aislop"
  fi
  if [ -z "$AS" ]; then
    skip "t5[C01 AC4]: aislop not resolvable here — ci --changes skipped with warning"
  else
    timeout 300 $AS ci --changes >"$TMP/aislop.log" 2>&1 \
      || { tail -n 20 "$TMP/aislop.log" >&2; fail "t5[C01 AC4]: aislop ci --changes not clean — an error-severity finding or a score-floor breach on the touched files"; }
    ok "t5[C01 AC4]: aislop ci --changes clean"
  fi
fi

# --- t6: tests/agent-perms shows no permission-row drift (AC5) ---------------
if want t6; then
  [ -f tests/agent-perms/surface.sh ] || fail "harness: tests/agent-perms/surface.sh missing"
  timeout 600 bash tests/agent-perms/surface.sh >"$TMP/agentperms.log" 2>&1 \
    || { tail -n 20 "$TMP/agentperms.log" >&2; fail "t6[C01 AC5]: tests/agent-perms not green — the prose-only change drifted a permission row"; }
  ok "t6[C01 AC5]: tests/agent-perms green — permission rows untouched"
fi

printf 'PASS: ad-352 checks (%d ok)\n' "$checks"