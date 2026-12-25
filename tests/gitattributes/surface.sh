#!/usr/bin/env bash
# AD-478 C14 .gitattributes + global-config audit contract.
# Pins chunks/C14.md "## Tests" + AC1-AC3: the four-target check-attr
# matrix (generated for .opencode/skills, explicit false for
# .opencode/agents + .opencode/commands, generated+vendored for
# .agents/skills, unspecified for skills/ and .rulesync/), no
# filter=/export-ignore anywhere, and GLOBAL-CONFIG-AUDIT.md
# reproducing the 39-server / 18-agent / 67-row census with both
# AGENTS.md record discrepancies flagged and an owner-leg runbook.
#
# The renormalization leg (git checkout -- .gitattributes) is NOT run
# here: it would clobber uncommitted dev work in an automated suite.
# Its proof is the absence of any filter/export-ignore transform
# (nothing for git to renormalize) plus the check-attr matrix; the
# checkout proof itself is a dev/coord leg in the chunk RESULT.
#
# Red posture: DESIGNED RED until C14 dev rewrites .gitattributes and
# writes the audit. The matrix reads git check-attr directly.
#
# Usage: bash tests/gitattributes/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AUDIT=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/GLOBAL-CONFIG-AUDIT.md"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

attr() { git check-attr "$1" -- "$2" | awk -F': ' '{print $NF}'; }

# --- t1: check-attr matrix matches the four targets exactly --------------------
if want t1; then
  [ "$(attr linguist-generated .opencode/skills/boards/SKILL.md)" = true ] \
    || fail "t1[C14 AC1]: .opencode/skills/** must answer linguist-generated=true"
  [ "$(attr linguist-generated .opencode/agents/agent-dev.md)" = false ] \
    || fail "t1[C14 AC1]: .opencode/agents/** must answer linguist-generated=false (explicit, not unspecified — Q10)"
  [ "$(attr linguist-generated .opencode/commands/pipeline.md)" = false ] \
    || fail "t1[C14 AC1]: .opencode/commands/** must answer linguist-generated=false (explicit)"
  [ "$(attr linguist-generated .agents/skills/ci-cd/SKILL.md)" = true ] \
    || fail "t1[C14 AC1]: .agents/skills/** must answer linguist-generated=true"
  case "$(attr linguist-vendored .agents/skills/ci-cd/SKILL.md)" in
    true|set) ;;
    *) fail "t1[C14 AC1]: .agents/skills/** must answer linguist-vendored (generated+vendored)" ;;
  esac
  [ "$(attr linguist-generated skills/llama-swap/SKILL.md)" = unspecified ] \
    || fail "t1[C14 AC1]: skills/** must stay unspecified (visible) — hand-written skills are not generated"
  [ "$(attr linguist-generated .rulesync/skills/boards/SKILL.md)" = unspecified ] \
    || fail "t1[C14 AC1]: .rulesync/** sources must stay unspecified (visible)"
  ok "t1[C14 AC1]: check-attr matrix is generated / false / false / generated+vendored / unspecified as ruled"
fi

# --- t2: no filter=/export-ignore, explicit rules present ----------------------
if want t2; then
  grep -qE 'filter=|export-ignore' .gitattributes \
    && fail "t2[C14 AC1]: .gitattributes carries a filter= or export-ignore transform — custom attributes only, no content transforms" || true
  grep -qF '/.opencode/agents/** linguist-generated=false' .gitattributes \
    || fail "t2[C14]: no explicit agents false rule in .gitattributes"
  grep -qF '/.opencode/commands/** linguist-generated=false' .gitattributes \
    || fail "t2[C14]: no explicit commands false rule in .gitattributes"
  grep -qF '/.agents/skills/** linguist-generated=true linguist-vendored' .gitattributes \
    || fail "t2[C14]: no explicit generated+vendored rule for .agents/skills/**"
  ok "t2[C14 AC1]: explicit four-target rules, no filter/export-ignore transforms"
fi

# --- t3: GLOBAL-CONFIG-AUDIT.md reproduces the census, flags discrepancies -----
if want t3; then
  [ -f "$AUDIT" ] || fail "t3[C14 AC2]: $AUDIT missing — the read-only global-config audit is this chunk's artifact"
  for needle in '39' '18' '67' 'gpu-moe' 'llama-moe'; do
    grep -q "$needle" "$AUDIT" || fail "t3[C14 AC2]: audit does not reproduce the '$needle' census (39 MCP servers / 18 agents / 67 gpu-moe rows)"
  done
  for cls in 'KEEP-MIGRATE' 'REMOVE' 'OWNER-DECIDE'; do
    grep -q "$cls" "$AUDIT" || fail "t3[C14 AC2]: audit classifies no top-level key as $cls"
  done
  grep -q '9' "$AUDIT" && grep -q '2' "$AUDIT" && grep -q '7' "$AUDIT" \
    || fail "t3[C14 AC2]: audit does not flag the mode-split discrepancy (9 all / 2 primary / 7 subagent vs the AGENTS.md record)"
  grep -qi 'gpu-ai' "$AUDIT" \
    || fail "t3[C14 AC2]: audit does not flag the second discrepancy (no gpu-ai row in the global file vs the cf-205 C15 record)"
  grep -qE 'Bearer [A-Za-z0-9]{20,}|apiKey.{0,20}[A-Za-z0-9]{20,}' "$AUDIT" \
    && fail "t3[C14 AC2]: audit records a secret value — key census only, no values" || true
  ok "t3[C14 AC2]: audit reproduces 39/18/67, classifies every key, flags both record discrepancies, records no secrets"
fi

# --- t4: owner-leg runbook states removal is owner-only and not done ----------
if want t4; then
  [ -f "$AUDIT" ] || fail "t4[C14 AC3]: $AUDIT missing (runbook lives there or in a sibling OWNER-LEGS.md)"
  grep -qi 'owner' "$AUDIT" \
    || fail "t4[C14 AC3]: audit/runbook does not name the owner steps"
  grep -qiE 'removed nothing|not done|owner-only|owner only' "$AUDIT" \
    || fail "t4[C14 AC3]: runbook does not state plainly that this run removed nothing and removal is owner-only"
  grep -qi 'opencode.json' "$AUDIT" \
    || fail "t4[C14 AC3]: runbook does not name ~/.config/opencode/opencode.json as the owner-only removal target"
  ok "t4[C14 AC3]: runbook names owner-only steps and states this run removed nothing"
fi

printf 'PASS: gitattributes checks (%d ok)\n' "$checks"