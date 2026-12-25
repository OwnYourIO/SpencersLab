#!/usr/bin/env bash
# AD-478 C09 card-runner defaults contract.
# Pins chunks/C09.md "## Tests" + AC1-AC3: no host literal anywhere in
# .opencode/plugin/, BOARD_DEFAULTS/FORGE_DEFAULTS carry null host/owner/
# repo defaults (non-host identifiers preserved), and the TS suites pin
# null defaults + config-override-wins + missing-config-degrades-to-null.
# The TS runtime floor (node --test) is run here; the pinned tsc gate
# (plugin-lanes-ts) is a dev/coord leg, not repeated in this suite.
#
# Red posture: DESIGNED RED until C09 dev externalizes the defaults.
#
# Usage: bash tests/card-runner-defaults/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: no host literal anywhere in the plugin --------------------------------
if want t1; then
  hits=$(grep -rn 'spencerslab\.com\|scifi\.farm' .opencode/plugin/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t1[C09 AC1]: host literals remain in the plugin: $hits"
  ok "t1[C09 AC1]: .opencode/plugin/ is host-free"
fi

# --- t2: BOARD_DEFAULTS / FORGE_DEFAULTS are null-defaulted, identifiers kept --
if want t2; then
  python3 - <<'PY' || fail "t2[C09 AC1]: BOARD_DEFAULTS/FORGE_DEFAULTS still carry host/owner/repo literals (want null defaults; non-host identifiers kept)"
import re, sys
text = open(".opencode/plugin/card-runner/core.ts").read()
board = re.search(r"const BOARD_DEFAULTS = (\{[^}]+\})", text).group(1)
forge = re.search(r"const FORGE_DEFAULTS = (\{[^}]+\})", text).group(1)
if "baseUrl" not in board or "null" not in board or "spencerslab" in board:
    print(f"BOARD_DEFAULTS={board}"); sys.exit(1)
for kept in ('boardTitle: "AI-Dev"', 'swimlaneTitle: "In Process"', 'timeoutListTitle: "Timeout"'):
    if kept not in board:
        print(f"BOARD_DEFAULTS lost the non-host identifier {kept}"); sys.exit(1)
if "baseUrl: null" not in forge or "owner: null" not in forge or "repo: null" not in forge:
    print(f"FORGE_DEFAULTS={forge} (want baseUrl/owner/repo null)"); sys.exit(1)
PY
  ok "t2[C09 AC1]: BOARD_DEFAULTS/FORGE_DEFAULTS are null-defaulted; non-host identifiers preserved"
fi

# --- t3: TS suites pin the null-default + override + degrade behaviour --------
if want t3; then
  grep -q 'baseUrl: null' tests/opencode/card-runner-core.test.ts \
    || fail "t3[C09]: card-runner-core.test.ts does not pin a null baseUrl default — the old wekan/git host pins must be replaced, not kept"
  grep -q 'owner: null' tests/opencode/card-runner-core.test.ts \
    || fail "t3[C09]: card-runner-core.test.ts does not pin null forge owner/repo defaults"
  grep -qi 'explicit.*baseUrl.*wins\|config.*wins over' tests/opencode/card-runner-core.test.ts \
    || fail "t3[C09]: no test proves an explicit board.baseUrl/forge.baseUrl config wins over the (now empty) defaults"
  grep -qi 'unset.*null\|missing.*null\|degrades to null\|null.*degrade' tests/opencode/card-runner-core.test.ts \
    || fail "t3[C09]: no test proves missing config degrades to null + report (no silent host substitution)"
  ok "t3[C09]: TS suites pin null defaults, config-override-wins and missing-config degrade"
fi

# --- t4: TS runtime floor on the two re-pinned suites --------------------------
if want t4; then
  node --test tests/opencode/card-runner-core.test.ts tests/opencode/card-runner-forge.test.ts >/dev/null 2>&1 \
    || fail "t4[C09 AC3]: node --test on card-runner-core/forge fails — the null-default contract is not satisfied by the plugin"
  ok "t4[C09 AC3]: card-runner-core + card-runner-forge TS suites pass under node --test"
fi

printf 'PASS: card-runner-defaults checks (%d ok)\n' "$checks"