#!/usr/bin/env bash
# AD-478 F03 governance artifacts contract (fusion port P3/P4/P5).
# Pins chunks/F03.md AC1-AC3: AD-480 C01 probe cross-reference in
# DISCOVERY-PROOF.md, the UNPLACED audit record covering every thinned
# agent body with a follow-up reference per flagged item, and the
# rewritten cicd-placement-law sanctioning flat renamed siblings
# (no "originals stay" law) at a generated .rulesync/skills home.
#
# Red posture: DESIGNED RED until F03 dev lands the cross-ref, the
# audit record and the placement-law skill.
#
# Usage: bash tests/fusion-governance/surface.sh            # g1..g3
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3; do WANT["g$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^g[1-3]$ ]] || fail "unknown check id '$a' (expected g1..g3)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }
FOLDER=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg"

# --- g1: AD-480 probe cross-reference (F03 P3) ---------------------------------
if want g1; then
  P="$FOLDER/DISCOVERY-PROOF.md"
  [ -f "$P" ] || fail "g1[F03 P3]: $P missing"
  python3 - "$P" <<'PY' || fail "g1[F03 P3 AC1]: DISCOVERY-PROOF.md does not cross-reference the AD-480 C01 probe (depth-1 rulesync, depth-1 catalog, skill://parent/child supporting-files) as corroboration of the flat-sibling proof"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
low = text.lower()
need = {
    "AD-480 probe": r"ad-480",
    "depth-1 rulesync": r"rulesync.{0,80}depth-1|depth-1.{0,80}rulesync",
    "depth-1 catalog": r"catalog.{0,80}depth-1|depth-1.{0,80}catalog",
    "skill://parent/child supporting-files": r"skill://parent/child.{0,120}supporting|supporting.{0,120}skill://parent/child",
    "corroborat": r"corroborat",
}
missing = [k for k, pat in need.items() if not re.search(pat, low, re.S)]
if missing:
    print("missing cross-reference element(s): " + "; ".join(missing)); sys.exit(1)
PY
  ok "g1[F03 P3 AC1]: DISCOVERY-PROOF.md cross-references the AD-480 C01 probe (depth-1 rulesync, depth-1 catalog, skill://parent/child supporting-files) as corroboration"
fi

# --- g2: UNPLACED audit completeness (F03 P4) ----------------------------------
if want g2; then
  A="$FOLDER/UNPLACED-AUDIT.md"
  [ -f "$A" ] || fail "g2[F03 P4 AC2]: $A missing — the audit result (including 'none found') must be recorded in the ticket folder"
  python3 - "$A" <<'PY' || fail "g2[F03 P4 AC2]: UNPLACED-AUDIT.md does not cover every thinned agent body, or a flagged item lacks a follow-up reference"
import glob, re, sys
audit = open(sys.argv[1], encoding="utf-8").read()
low = audit.lower()
# Thinned bodies are the C08-thinned sources: every .rulesync/subagents
# source except the two OUT-roster files (agent-board, agent-fuser) that
# C08 never thinned. A body is covered when the audit names its agent.
thinned = sorted(p.split("/")[-1][:-3] for p in glob.glob(".rulesync/subagents/*.md"))
thinned = [n for n in thinned if n not in ("agent-board", "agent-fuser")]
missing = [n for n in thinned if n not in audit]
if missing:
    print("audit does not name thinned body(ies): " + ", ".join(missing)); sys.exit(1)
# Every flagged item must carry a follow-up reference (card id / coord-handed
# list entry), never a silent drop or an invented home.
flagged = [ln for ln in audit.splitlines() if re.match(r"^\s*[-*]\s.*\bUNPLACED\b", ln, re.I)]
for ln in flagged:
    if not re.search(r"AD-\d+|follow-?up|coord|inbox|card", ln, re.I):
        print(f"flagged UNPLACED item without a follow-up reference: {ln}"); sys.exit(1)
if not re.search(r"\bnone found\b|no unplaced|zero unplaced", low) and not flagged:
    print("audit neither lists flagged items nor states 'none found'"); sys.exit(1)
PY
  ok "g2[F03 P4 AC2]: UNPLACED audit names every thinned body; flagged items carry follow-up references, none silently dropped"
fi

# --- g3: cicd-placement-law flat renamed-sibling shape (F03 P5) ----------------
if want g3; then
  S=".rulesync/skills/cicd-placement-law/SKILL.md"
  [ -f "$S" ] || fail "g3[F03 P5 AC3]: $S missing — the rewritten placement law homes as a generated .rulesync/skills skill"
  python3 - "$S" <<'PY' || fail "g3[F03 P5 AC3]: cicd-placement-law does not sanction flat renamed siblings / depth-1 discovery, or still carries the rejected 'originals stay' law"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.match(r"^---\n(.*?)\n---", text, re.S)
name = re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else None
if name != "cicd-placement-law":
    print(f"frontmatter name={name!r}, want 'cicd-placement-law' (bare leaf load)"); sys.exit(1)
low = text.lower()
if "originals stay" in low:
    print("rejected 'originals stay' law survives in cicd-placement-law"); sys.exit(1)
need = {
    "flat": r"\bflat\b",
    "sibling": r"sibling",
    "depth-1": r"depth-1",
    "discovery-proven / discovery proven": r"discovery[ -]proven",
    "prefixed frontmatter names": r"prefixed.{0,60}frontmatter|frontmatter.{0,60}prefixed",
    "nesting is not a home": r"nesting.{0,60}not a home|nested.{0,60}not a home",
}
missing = [k for k, pat in need.items() if not re.search(pat, low, re.S)]
if missing:
    print("placement-law element(s) missing: " + "; ".join(missing)); sys.exit(1)
PY
  [ -f .opencode/skills/cicd-placement-law/SKILL.md ] \
    || fail "g3[F03 P5 AC4]: generated twin .opencode/skills/cicd-placement-law/SKILL.md missing — run rulesync generate, never hand-edit"
  rulesync generate --check >/dev/null 2>&1 \
    || fail "g3[F03 P5 AC4]: rulesync generate --check fails — the placement-law skill is not regenerated in sync"
  ok "g3[F03 P5 AC3/AC4]: cicd-placement-law sanctions flat renamed siblings (depth-1, discovery-proven), no 'originals stay', loads by bare leaf name, generated twin in sync"
fi

printf 'PASS: fusion-governance checks (%d ok)\n' "$checks"
