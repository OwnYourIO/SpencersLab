#!/usr/bin/env bash
# AD-478 C11 AGENTS.md (overview.md) de-hosting contract.
# Pins chunks/C11.md "## Tests" + AC1-AC2: every remaining
# spencerslab.com/scifi.farm hit in .rulesync/rules/overview.md is a
# dated record (history, labelled as such) — live facts cite the
# control-card pointer / C10 inventory instead of restating hosts —
# and AGENTS.md is the regenerated mirror, not a hand edit.
#
# Red posture: DESIGNED RED until C11 dev de-hosts the live facts.
# Dated records (cf-143 D27, cf-205 C15, AD-296) are kept verbatim by
# design; the arm therefore requires a date/ID marker on every
# remaining host line, not zero hosts.
#
# Usage: bash tests/agents-md/surface.sh            # t1..t5
# F02 re-pin (2026-12-24): t4-t5 pin the AD-479 global-cleanup record
# line and the settled present-tense rename prose (F02).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: residue-only host census — every remaining hit is a dated record -----
if want t1; then
  python3 - <<'PY' || fail "t1[C11 AC1]: a live-fact host literal remains in overview.md (no date/ID marker) — live facts cite the pointer/inventory, only dated records keep hosts"
import re, sys
# Dated-record entries are wrapped paragraphs: a host line carries its
# cf-/AD- id, date or record/history label on a neighbouring line of the
# same entry, not necessarily on the host line itself (cf-160 record).
# So the check is per entry block (split on blank lines), not per line.
bad = []
for block in open(".rulesync/rules/overview.md").read().split("\n\n"):
    if re.search(r"spencerslab\.com|scifi\.farm", block):
        if not re.search(r"cf-\d+|AD-\d+|2026-\d\d-\d\d|RECORD|record|history|dated", block):
            bad.append(block.strip().splitlines()[0][:110])
if bad:
    print("\n".join(bad)); sys.exit(1)
PY
  ok "t1[C11 AC1]: every remaining host hit in overview.md is a dated record"
fi

# --- t2: live facts cite the pointer / inventory instead ------------------------
if want t2; then
  grep -qi 'site-facts\|control-card\|control card' .rulesync/rules/overview.md \
    || fail "t2[C11]: overview.md does not cite the control-card site-facts pointer for live facts"
  grep -q 'opencode.jsonc' .rulesync/rules/overview.md \
    || fail "t2[C11]: overview.md does not cite the .opencode/opencode.jsonc endpoint inventory (C10)"
  grep -q 'GPU_AI_' .rulesync/rules/overview.md \
    || fail "t2[C11]: overview.md does not name the planned post-merge C10 GPU_AI_* inventory vars"
  grep -q 'opencode.jsonc' AGENTS.md \
    || fail "t2[C11 AC2]: generated AGENTS.md does not carry the inventory citation — the source change must be regenerated, never hand-edited into AGENTS.md"
  ok "t2[C11]: live facts cite the site-facts pointer and the opencode.jsonc inventory (source + generated)"
fi

# --- t3: generated mirror in sync -----------------------------------------------
if want t3; then
  rulesync generate --check >/dev/null 2>&1 \
    || fail "t3[C11 AC2]: rulesync generate --check fails — AGENTS.md was hand-edited or the source was not regenerated"
  ok "t3[C11 AC2]: rulesync generate --check passes (AGENTS.md is generated from overview.md)"
fi

# --- t4: AD-479 global-cleanup record line; stale AD-296 claim corrected (F02) -
if want t4; then
  grep -q 'AD-479 record' .rulesync/rules/overview.md \
    || fail "t4[F02 AC2]: overview.md lacks the AD-479 global-cleanup record line (18-id fleet + dead ./skill/ path removed owner-signed 2026-12-23)"
  python3 - <<'PY' || fail "t4[F02 AC2]: the AD-479 record must state the 18-id fleet and ./skill/ were removed 2026-12-23 with the AD-479 DECISIONS GLOBAL-CONFIG-AUDIT as audit of record"
import re, sys
text = open(".rulesync/rules/overview.md", encoding="utf-8").read()
found = any("AD-479 record" in b and re.search(r"18[- ]id", b) and "./skill/" in b and "2026-12-23" in b and "GLOBAL-CONFIG-AUDIT" in b for b in text.split("\n\n"))
if not found:
    print("no AD-479 record block carries 18-id fleet + ./skill/ + 2026-12-23 + GLOBAL-CONFIG-AUDIT"); sys.exit(1)
PY
  ok "t4[F02 AC2]: AD-479 global-cleanup record line present (18-id fleet + ./skill/ removed 2026-12-23, audit of record cited)"
fi

# --- t5: settled present-tense rename prose (F02 AC3) -------------------------
if want t5; then
  grep -q 'until then' .rulesync/skills/agents/SKILL.md \
    && fail "t5[F02 AC3]: agents/SKILL.md still carries 'until then' transitional prose — the rename/split is settled present tense"
  python3 - <<'PY' || fail "t5[F02 AC3]: overview.md still uses 'hidden pipeline-* skills' family phrasing — the renamed agents/agents-role-* family is the present tense"
import re, sys
text = open(".rulesync/rules/overview.md", encoding="utf-8").read()
if re.search(r"hidden\s+`pipeline-\*`", text) or re.search(r"lives in the hidden\s+`pipeline-\*`", text):
    print("hidden pipeline-* skills phrasing survives"); sys.exit(1)
if "agents-role-<role>" not in text:
    print("renamed agents-role-* family not named in overview.md"); sys.exit(1)
PY
  ok "t5[F02 AC3]: no 'until then' in agents/SKILL.md; overview.md names the renamed agents/agents-role-* family"
fi

printf 'PASS: agents-md checks (%d ok)\n' "$checks"