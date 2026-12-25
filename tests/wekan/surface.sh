#!/usr/bin/env bash
# AD-478 C07 wekan fold contract (mirrored source trees).
# Pins chunks/C07.md "## Tests" + AC1-AC2: skills/wekan parent + the three
# sources mirrored under skills/wekan/<source>/ with their internal
# references/ and scripts/ layout preserved, the three top-level entry
# points gone, mirrored SKILL.md files demoted to reference documents
# (no skill frontmatter), the parent carrying no process prose, and the
# CARD.yaml / board-context schema needles present at the mirrored path.
#
# Red posture: DESIGNED RED until C07 dev folds the sources.
#
# Usage: bash tests/wekan/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/wekan-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

SOURCES=(wekan-api wekan-board-provision wekan-mcp)

# --- t1: parent + mirrored trees, top-level entry points gone ------------------
if want t1; then
  grep -qE '^name:\s*wekan\s*$' skills/wekan/SKILL.md \
    || fail "t1[C07 AC1]: skills/wekan/SKILL.md missing or not the wekan parent (name: wekan)"
  for src in "${SOURCES[@]}"; do
    [ -f "skills/wekan/$src/SKILL.md" ] || fail "t1[C07 AC1]: mirrored skills/wekan/$src/SKILL.md missing"
    [ -d "skills/wekan/$src/references" ] || fail "t1[C07 AC1]: skills/wekan/$src/references/ missing — the mirror preserves each source's internal layout (Q22)"
    [ ! -d "skills/$src" ] || fail "t1[C07 AC1]: top-level skills/$src still exists — the fold removes the three entry points"
  done
  [ -f skills/wekan/wekan-api/scripts/boards_crud.py ] \
    || fail "t1[C07 AC1]: wekan-api Python scripts did not land at their source-relative paths under skills/wekan/wekan-api/"
  scripts=$(ls skills/wekan/wekan-api/scripts/*.py 2>/dev/null | wc -l)
  [ "$scripts" -ge 6 ] || fail "t1[C07 AC1]: wekan-api scripts/ has $scripts Python files, want the six from the source"
  ok "t1[C07 AC1]: wekan parent + three mirrored trees (references/ and scripts/ preserved), top-level entry points gone"
fi

# --- t2: mirrored SKILL.md files are reference documents, not skills -----------
if want t2; then
  python3 - "${SOURCES[@]}" <<'PY' || fail "t2[C07 AC1]: a mirrored SKILL.md still carries skill frontmatter (name:/description:) — the fold demotes it to a reference document"
import sys
for src in sys.argv[1:]:
    text = open(f"skills/wekan/{src}/SKILL.md").read()
    if text.startswith("---") and "\nname:" in text[:400]:
        print(f"skills/wekan/{src}/SKILL.md still opens with skill frontmatter"); sys.exit(1)
    if not text.lstrip().startswith("#"):
        print(f"skills/wekan/{src}/SKILL.md does not open with a plain heading"); sys.exit(1)
PY
  grep -q 'wekan-mcp/SKILL.md' skills/wekan/SKILL.md \
    && grep -q 'wekan-api/SKILL.md' skills/wekan/SKILL.md \
    && grep -q 'wekan-board-provision/SKILL.md' skills/wekan/SKILL.md \
    || fail "t2[C07]: wekan parent router does not name all three mirrored homes"
  ok "t2[C07 AC1]: mirrored SKILL.md files have no frontmatter; parent router names all three homes"
fi

# --- t3: parent carries no process prose ----------------------------------------
if want t3; then
  hits=$(grep -n 'pipeline_claim\|Stage map' skills/wekan/SKILL.md || true)
  [ -z "$hits" ] || fail "t3[C07 AC1]: wekan parent carries process prose (pickup/kickoff/reconcile live in boards-*): $hits"
  grep -qi 'boards-' skills/wekan/SKILL.md \
    || fail "t3[C07]: parent does not name the boards-* process homes it defers to"
  ok "t3[C07 AC1]: wekan parent is mechanics-only, deferring process to boards-*"
fi

# --- t4: schema needles present at the mirrored paths ---------------------------
if want t4; then
  grep -q 'CARD.yaml' skills/wekan/wekan-mcp/SKILL.md \
    || fail "t4[C07 AC2]: CARD.yaml schema needle missing from the mirrored wekan-mcp skill — mechanics are folded, not rewritten"
  grep -q 'preload_board' skills/wekan/wekan-mcp/SKILL.md \
    || fail "t4[C07 AC2]: preload_board mechanics missing from the mirrored wekan-mcp skill"
  grep -q 'get_card_details' skills/wekan/wekan-mcp/SKILL.md \
    || fail "t4[C07 AC2]: call-shape table missing from the mirrored wekan-mcp skill"
  grep -q 'provision' skills/wekan/wekan-board-provision/SKILL.md \
    || fail "t4[C07 AC2]: provisioning mechanics missing from the mirrored wekan-board-provision skill"
  ok "t4[C07 AC2]: CARD.yaml / preload_board / call-shape schema needles present at the mirrored paths"
fi

printf 'PASS: wekan checks (%d ok)\n' "$checks"